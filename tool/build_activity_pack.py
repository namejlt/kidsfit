#!/usr/bin/env python3
"""Build the reviewed KidsFit coordination activity pack.

The narrative source is docs/COORDINATION-ACTIVITY-LIBRARY.md.  This script
parses sections 4.1-4.4 directly and applies the item-by-item human curation
stored in tool/activity_overrides.json.  Output is deterministic UTF-8 JSON.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass, replace
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
DOC_PATH = ROOT / "docs" / "COORDINATION-ACTIVITY-LIBRARY.md"
OVERRIDES_PATH = ROOT / "tool" / "activity_overrides.json"
OUTPUT_PATH = ROOT / "kidsfit_app" / "assets" / "content" / "activities.json"

SCHEMA_VERSION = 1
PACK_VERSION = "2026-12-29.1"
REVIEW_STATUS = "owner_approved"
REVIEWER = "项目负责人（用户确认，非临床审查）"
REVIEW_DATE = "2026-12-29"
VALID_UNTIL = "2027-12-28"
PACK_NOTE = (
    "运动建议不能替代医疗评估或治疗。本数据由项目负责人确认，"
    "但不是临床审查；各项来源引用是通用证据或设计依据锚点，"
    "不代表该游戏的特异性效果或个体效果保证。请按孩子当天状态选择活动，"
    "特殊健康状况请先咨询专业人员。"
)

AGE_BANDS = ("3-5", "6-8", "9-12")
MINUTES_BY_AGE = {"3-5": 4, "6-8": 5, "9-12": 6}
COORDINATION_CODES = tuple(f"C{i}" for i in range(1, 8))
ALLOWED_COORDINATION = set(COORDINATION_CODES)
FMS_TAGS = ("移动", "稳定", "操控")
ALLOWED_FMS = set(FMS_TAGS)

EXPECTED_IDS = tuple(f"KF-CO-{number:02d}" for number in range(1, 31))
EXPECTED_AGE_COUNTS = {age: 10 for age in AGE_BANDS}

STOP_CONDITIONS = (
    "出现疼痛、头晕、胸闷、明显害怕或身体不适时，立即停止并告诉家长；"
    "不要坚持完成。"
)
DESIGN_LABEL = "具体游戏规则与渐进：经验性设计"
MATERIALS_LICENSE = (
    "活动文字：项目原创整理；未使用第三方图片或音频素材；"
    "界面图标使用 Material Icons（Apache-2.0）。"
)
REVIEW_NOTE = (
    "项目负责人确认已审核；本数据不包含具名儿科或运动医学专家签核。"
    "特殊健康状况请先咨询专业人员。"
)
SKIP_PREFIX = "先跳过这个游戏"

EVIDENCE_LABELS = {
    "C1": "综述支持（存在异质性与局限）",
    "C2": "综述支持（存在异质性与局限）",
    "C3": "综述支持（存在异质性与局限）",
    "C4": "综述支持（存在异质性与局限）",
    "C5": "有限证据/研究阶段",
    "C6": "经验性设计（直接证据不足）",
    "C7": "经验性设计（直接证据不足）",
}
EVIDENCE_BOUNDARIES = {
    "C1": "儿童基本动作技能干预有系统综述与Meta分析支持，但研究存在异质性和局限，不等于本游戏或个体效果保证",
    "C2": "儿童基本动作技能干预有系统综述与Meta分析支持，但研究存在异质性和局限，不等于本游戏或个体效果保证",
    "C3": "儿童基本动作技能干预有系统综述与Meta分析支持，但研究存在异质性和局限，不等于本游戏或个体效果保证",
    "C4": "儿童基本动作技能干预有系统综述与Meta分析支持，但研究存在异质性和局限，不等于本游戏或个体效果保证",
    "C5": "节奏同步、节拍与动作协调的训练有初步研究，但具体游戏规则和迁移仍未充分验证",
    "C6": "反应转换训练的研究有限，本游戏为经验性设计",
    "C7": "动作计划/问题解决类游戏的具体规则与迁移缺少直接验证",
}

ACTIVITY_COLUMNS = (
    "编号",
    "游戏名称",
    "主目标（辅）",
    "怎么玩（原版）",
    "降阶 → 进阶",
    "空间·器材·声音",
    "安全与适配",
)
FMS_COLUMNS = ("年龄组", "活动与参考 FMS 领域", "覆盖")

TOP_LEVEL_FIELDS = (
    "schemaVersion",
    "packVersion",
    "reviewStatus",
    "reviewer",
    "reviewDate",
    "validUntil",
    "note",
    "activities",
)
ACTIVITY_FIELDS = (
    "id",
    "version",
    "status",
    "title",
    "ageBand",
    "estimatedMinutes",
    "icon",
    "primaryCoordination",
    "secondaryCoordination",
    "fmsTags",
    "equipment",
    "equipmentAlternative",
    "skipReason",
    "lengthMeters",
    "widthMeters",
    "soundLevel",
    "screenRequired",
    "requiresJump",
    "howToPlay",
    "steps",
    "lowerStep",
    "progressStep",
    "safety",
    "stopConditions",
    "evidenceLabel",
    "designLabel",
    "evidenceBoundary",
    "canSolo",
    "canWithFamily",
    "sourceRefs",
    "fmsPrimary",
    "materialsLicense",
    "reviewNote",
)
OVERRIDE_FIELDS = (
    "id",
    "icon",
    "equipment",
    "equipmentAlternative",
    "skipReason",
    "requiresJump",
    "soundLevel",
    "steps",
    "canSolo",
    "canSoloRationale",
    "sourceRefs",
)

ALLOWED_DISCLAIMER = "运动建议不能替代医疗评估或治疗"
BANNED_CLAIM_TERMS = (
    "治愈",
    "治疗",
    "根治",
    "包治",
    "康复",
    "疗效",
    "有效训练处方",
    "训练处方",
    "保证提高",
    "保证提升",
    "保证改善",
    "保证有效",
    "健康分",
    "协调性评分",
    "提高成绩",
    "提升成绩",
    "提高协调性",
    "提升协调性",
    "改善协调性",
    "改变大脑",
    "预防疾病",
)

_BR_RE = re.compile(r"<br\s*/?>", re.IGNORECASE)
_ID_RE = re.compile(r"KF-CO-(?:0[1-9]|[12]\d|30)")
_ICON_RE = re.compile(r"[a-z][a-z0-9_]*")
_TARGET_RE = re.compile(r"(C[1-7])(?:（([^（）]+)）)?")
_CODE_RE = re.compile(r"C[1-7]")
_FMS_ENTRY_RE = re.compile(
    r"(KF-CO-\d{2})\s+((?:移动|稳定|操控)(?:/(?:移动|稳定|操控))*)"
)
_DIMENSION_RE = re.compile(r"(?<![\d.])(\d+)\s*[×xX]\s*(\d+)\s*米")


class PackError(ValueError):
    """Raised when source text, curation, or generated content is inconsistent."""


def require(condition: bool, message: str) -> None:
    if not condition:
        raise PackError(message)


@dataclass(frozen=True)
class SourceActivity:
    """Raw narrative fields extracted from sections 4.1-4.3."""

    id: str
    title: str
    age_band: str
    primary: str
    secondary: tuple[str, ...]
    how_to_play: str
    lower_step: str
    progress_step: str
    space_raw: str
    equipment_raw: str
    sound_raw: str
    safety: str
    length_meters: int | None
    width_meters: int | None
    fms_tags: tuple[str, ...] = ()


def _is_escaped(text: str, index: int) -> bool:
    backslashes = 0
    index -= 1
    while index >= 0 and text[index] == "\\":
        backslashes += 1
        index -= 1
    return backslashes % 2 == 1


def _clean_cell(text: str) -> str:
    """Remove table-only line breaks while retaining the cell's wording."""

    text = _BR_RE.sub(" ", text)
    return re.sub(r"\s+", " ", text).strip()


def split_markdown_row(line: str) -> list[str]:
    """Split one GFM table row, respecting escaped pipes and inline code."""

    text = line.strip()
    require(len(text) >= 2 and text.startswith("|"), f"不是 Markdown 表格行：{line!r}")
    if text.endswith("|") and not _is_escaped(text, len(text) - 1):
        inner = text[1:-1]
    else:
        inner = text[1:]

    cells: list[str] = []
    buffer: list[str] = []
    in_code = False
    index = 0
    escaped_character = False
    while index < len(inner):
        char = inner[index]
        if escaped_character:
            buffer.append(char)
            escaped_character = False
            index += 1
            continue
        if char == "\\":
            if index + 1 < len(inner) and inner[index + 1] in r"\|`*{}[]()#+-.!_":
                escaped_character = True
                index += 1
                continue
            buffer.append(char)
            index += 1
            continue
        if char == "`":
            in_code = not in_code
            buffer.append(char)
            index += 1
            continue
        if char == "|" and not in_code:
            cells.append(_clean_cell("".join(buffer)))
            buffer = []
            index += 1
            continue
        buffer.append(char)
        index += 1

    require(not escaped_character, f"表格行以未完成的转义结束：{line!r}")
    require(not in_code, f"表格行有未闭合的行内代码标记：{line!r}")
    cells.append(_clean_cell("".join(buffer)))
    return cells


def _is_separator_row(line: str) -> bool:
    cells = split_markdown_row(line)
    return bool(cells) and all(re.fullmatch(r":?-{3,}:?", cell) for cell in cells)


def parse_dimensions(space_label: str) -> tuple[int | None, int | None]:
    """Read an explicit ``L×W 米`` venue size; never infer a missing dimension.

    The first source dimension is stored as length and the second as width.
    Ranges such as ``2–3 米`` are one-dimensional route lengths, not venue
    dimensions, so both values remain null.  ``3×3 米以上`` explicitly states
    a 3-by-3-metre minimum, so it yields 3 and 3.
    """

    match = _DIMENSION_RE.search(space_label)
    if match is None:
        return None, None
    return int(match.group(1)), int(match.group(2))


def _parse_activity_row(cells: list[str], age_band: str) -> SourceActivity:
    require(len(cells) == len(ACTIVITY_COLUMNS), f"活动表行列数异常：{cells!r}")
    (
        activity_id,
        title,
        target_text,
        how_to_play,
        progression,
        space_text,
        safety,
    ) = cells
    require(_ID_RE.fullmatch(activity_id) is not None, f"活动编号异常：{activity_id!r}")
    require(bool(title), f"{activity_id} 缺少标题")
    require(bool(how_to_play), f"{activity_id} 缺少玩法")
    require(bool(safety), f"{activity_id} 缺少安全文本")

    target_match = _TARGET_RE.fullmatch(target_text)
    require(target_match is not None, f"{activity_id} 的目标格式无法解析：{target_text!r}")
    primary = target_match.group(1)
    secondary_text = target_match.group(2)
    secondary = tuple(secondary_text.split("、")) if secondary_text else ()
    require(
        all(_CODE_RE.fullmatch(code) is not None for code in secondary),
        f"{activity_id} 的辅目标异常：{secondary!r}",
    )
    require(
        len(set(secondary)) == len(secondary),
        f"{activity_id} 的辅目标重复：{secondary!r}",
    )
    require(primary not in secondary, f"{activity_id} 主目标不应重复出现在辅目标中")

    progression_parts = progression.split("→")
    require(
        len(progression_parts) == 2,
        f"{activity_id} 的“降阶 → 进阶”应为两段：{progression!r}",
    )
    lower_step, progress_step = (part.strip() for part in progression_parts)
    require(bool(lower_step) and bool(progress_step), f"{activity_id} 缺少降阶或进阶")

    space_parts = space_text.split("；")
    require(
        len(space_parts) == 3,
        f"{activity_id} 的“空间·器材·声音”应有三个分号分段：{space_text!r}",
    )
    space_raw, equipment_raw, sound_raw = (part.strip() for part in space_parts)
    require(bool(space_raw) and bool(equipment_raw) and bool(sound_raw), f"{activity_id} 环境字段不完整")
    length_meters, width_meters = parse_dimensions(space_raw)

    return SourceActivity(
        id=activity_id,
        title=title,
        age_band=age_band,
        primary=primary,
        secondary=secondary,
        how_to_play=how_to_play,
        lower_step=lower_step,
        progress_step=progress_step,
        space_raw=space_raw,
        equipment_raw=equipment_raw,
        sound_raw=sound_raw,
        safety=safety,
        length_meters=length_meters,
        width_meters=width_meters,
    )


def parse_source_document(text: str) -> list[SourceActivity]:
    """Parse the 30 activity rows and the section 4.4 FMS map."""

    lines = text.splitlines()
    modes = {
        "### 4.1 ": ("activities", "3-5"),
        "### 4.2 ": ("activities", "6-8"),
        "### 4.3 ": ("activities", "9-12"),
        "### 4.4 ": ("fms", None),
    }
    parsed_activities: list[SourceActivity] = []
    fms_map: dict[str, tuple[str, ...]] = {}
    fms_age_by_id: dict[str, str] = {}
    mode: str | None = None
    age_band: str | None = None
    index = 0

    while index < len(lines):
        line = lines[index].strip()
        matched_heading = next(
            (prefix for prefix in modes if line.startswith(prefix)), None
        )
        if matched_heading is not None:
            mode, age_band = modes[matched_heading]
            index += 1
            continue
        if line.startswith("## ") or line.startswith("### "):
            mode = None
            age_band = None
            index += 1
            continue

        if mode == "activities" and line.startswith("| 编号 |"):
            require(age_band is not None, "活动表缺少年龄组上下文")
            header = split_markdown_row(line)
            require(
                tuple(header) == ACTIVITY_COLUMNS,
                f"活动表表头不符合契约：{header!r}",
            )
            require(
                index + 1 < len(lines) and _is_separator_row(lines[index + 1]),
                "活动表缺少 Markdown 分隔行",
            )
            index += 2
            while index < len(lines) and lines[index].strip().startswith("|"):
                cells = split_markdown_row(lines[index])
                parsed_activities.append(_parse_activity_row(cells, age_band))
                index += 1
            continue

        if mode == "fms" and line.startswith("| 年龄组 |"):
            header = split_markdown_row(line)
            require(tuple(header) == FMS_COLUMNS, f"FMS 表表头不符合契约：{header!r}")
            require(
                index + 1 < len(lines) and _is_separator_row(lines[index + 1]),
                "FMS 表缺少 Markdown 分隔行",
            )
            index += 2
            while index < len(lines) and lines[index].strip().startswith("|"):
                cells = split_markdown_row(lines[index])
                require(len(cells) == len(FMS_COLUMNS), f"FMS 表行列数异常：{cells!r}")
                row_age = cells[0].replace("–", "-").replace("—", "-").replace(" 岁", "").strip()
                require(row_age in AGE_BANDS, f"FMS 表年龄组异常：{cells[0]!r}")
                entries = cells[1].split("；")
                for entry in entries:
                    match = _FMS_ENTRY_RE.fullmatch(entry.strip())
                    require(match is not None, f"FMS 映射无法解析：{entry!r}")
                    activity_id, tag_text = match.groups()
                    tags = tuple(tag_text.split("/"))
                    require(
                        all(tag in ALLOWED_FMS for tag in tags) and len(set(tags)) == len(tags),
                        f"{activity_id} 的 FMS 标签不合法或重复：{tags!r}",
                    )
                    require(activity_id not in fms_map, f"FMS 映射重复：{activity_id}")
                    fms_map[activity_id] = tags
                    fms_age_by_id[activity_id] = row_age
                coverage = set(re.findall(r"移动|稳定|操控", cells[2]))
                require(coverage == ALLOWED_FMS, f"{row_age} 的 FMS 覆盖列不完整：{cells[2]!r}")
                index += 1
            continue

        index += 1

    ids = [activity.id for activity in parsed_activities]
    require(
        ids == list(EXPECTED_IDS),
        f"活动编号应为 KF-CO-01..30 且按顺序排列，实际为：{ids!r}",
    )
    require(len(set(ids)) == len(ids), "活动编号有重复")
    age_counts = {
        age: sum(activity.age_band == age for activity in parsed_activities)
        for age in AGE_BANDS
    }
    require(age_counts == EXPECTED_AGE_COUNTS, f"年龄组数量异常：{age_counts!r}")

    require(
        set(fms_map) == set(EXPECTED_IDS),
        f"FMS 表应覆盖 30 项，缺少={sorted(set(EXPECTED_IDS) - set(fms_map))}，"
        f"多出={sorted(set(fms_map) - set(EXPECTED_IDS))}",
    )
    by_age_tags = {age: set() for age in AGE_BANDS}
    for activity in parsed_activities:
        require(
            fms_age_by_id.get(activity.id) == activity.age_band,
            f"{activity.id} 在 FMS 表和活动表中的年龄组不一致",
        )
        by_age_tags[activity.age_band].update(fms_map[activity.id])
    for age in AGE_BANDS:
        require(
            by_age_tags[age] == ALLOWED_FMS,
            f"{age} 的 FMS 标签未覆盖移动/稳定/操控：{sorted(by_age_tags[age])}",
        )

    enriched = [
        replace(activity, fms_tags=fms_map[activity.id])
        for activity in parsed_activities
    ]
    return enriched


def _require_string(value: Any, label: str, *, allow_empty: bool = False) -> str:
    require(type(value) is str, f"{label} 应为字符串")
    require(bool(value.strip()) or allow_empty, f"{label} 不能为空")
    return value


def _require_string_list(
    value: Any,
    label: str,
    *,
    minimum: int = 0,
    maximum: int | None = None,
) -> list[str]:
    require(type(value) is list, f"{label} 应为字符串数组")
    require(len(value) >= minimum, f"{label} 至少需要 {minimum} 项")
    if maximum is not None:
        require(len(value) <= maximum, f"{label} 最多允许 {maximum} 项")
    for position, entry in enumerate(value):
        _require_string(entry, f"{label}[{position}]")
    require(len(set(value)) == len(value), f"{label} 不应包含重复项")
    return value


def load_overrides(path: Path = OVERRIDES_PATH) -> dict[str, dict[str, Any]]:
    """Load and structurally validate the human-curated overrides."""

    data = json.loads(path.read_text(encoding="utf-8"))
    require(type(data) is dict, "overrides 顶层应为对象")
    require(
        set(data) == {"notes", "activities"},
        "overrides 顶层字段应仅为 notes 与 activities",
    )
    _require_string_list(data["notes"], "overrides.notes", minimum=1)
    rows = data["activities"]
    require(type(rows) is list, "overrides.activities 应为数组")
    require(len(rows) == len(EXPECTED_IDS), f"overrides 应包含 30 项，实际 {len(rows)} 项")

    result: dict[str, dict[str, Any]] = {}
    ordered_ids: list[str] = []
    for position, row in enumerate(rows):
        require(type(row) is dict, f"overrides.activities[{position}] 应为对象")
        missing = set(OVERRIDE_FIELDS) - set(row)
        extra = set(row) - set(OVERRIDE_FIELDS)
        require(not missing, f"overrides[{position}] 缺少字段：{sorted(missing)}")
        require(not extra, f"overrides[{position}] 含未知字段：{sorted(extra)}")
        activity_id = _require_string(row["id"], f"overrides[{position}].id")
        require(
            _ID_RE.fullmatch(activity_id) is not None,
            f"overrides 中的活动编号异常：{activity_id!r}",
        )
        require(activity_id not in result, f"overrides 中活动编号重复：{activity_id}")
        ordered_ids.append(activity_id)
        label = activity_id

        icon = _require_string(row["icon"], f"{label}.icon")
        require(_ICON_RE.fullmatch(icon) is not None, f"{label}.icon 应为 snake_case 图标名")

        equipment = _require_string_list(row["equipment"], f"{label}.equipment", minimum=1, maximum=6)
        require(
            "无器材" not in equipment or equipment == ["无器材"],
            f"{label}.equipment 中“无器材”不能和其他器材混列",
        )

        alternative = _require_string(row["equipmentAlternative"], f"{label}.equipmentAlternative")
        require(alternative.startswith(("不需要替代：", "缺少", "没有")), f"{label}.equipmentAlternative 未说明替代或跳过决策")

        skip_reason = row["skipReason"]
        require(skip_reason is None or type(skip_reason) is str, f"{label}.skipReason 应为字符串或 null")
        if skip_reason is not None:
            require(skip_reason.startswith(SKIP_PREFIX), f"{label}.skipReason 应以“{SKIP_PREFIX}”开头")
            require("先跳过" in alternative, f"{label}.skipReason 与 equipmentAlternative 应一致说明需跳过")

        require(
            type(row["requiresJump"]) is bool,
            f"{label}.requiresJump 应为布尔值（原版玩法是否必须有双脚离地或跳跃）",
        )
        sound_level = _require_string(row["soundLevel"], f"{label}.soundLevel")
        steps = _require_string_list(row["steps"], f"{label}.steps", minimum=2, maximum=4)
        for step_index, step in enumerate(steps, start=1):
            require(
                "\n" not in step and _BR_RE.search(step) is None,
                f"{label}.steps[{step_index}] 尚未清理换行",
            )
        require(type(row["canSolo"]) is bool, f"{label}.canSolo 应为布尔值")
        _require_string(row["canSoloRationale"], f"{label}.canSoloRationale")
        source_refs = _require_string_list(row["sourceRefs"], f"{label}.sourceRefs", minimum=1)
        for ref in source_refs:
            require(
                "\n" not in ref and _BR_RE.search(ref) is None,
                f"{label}.sourceRefs 含有未清理换行",
            )

        result[activity_id] = {
            "id": activity_id,
            "icon": icon,
            "equipment": equipment,
            "equipmentAlternative": alternative,
            "skipReason": skip_reason,
            "requiresJump": row["requiresJump"],
            "soundLevel": sound_level,
            "steps": steps,
            "canSolo": row["canSolo"],
            "canSoloRationale": row["canSoloRationale"],
            "sourceRefs": source_refs,
        }

    require(
        ordered_ids == list(EXPECTED_IDS),
        "overrides.activities 应按 KF-CO-01..30 顺序排列",
    )
    return result


def _required_equipment(equipment: list[str]) -> list[str]:
    return [
        item
        for item in equipment
        if item != "无器材" and "可选" not in item
    ]


def _iter_strings(value: Any, path: str = "$") -> tuple[tuple[str, str], ...]:
    found: list[tuple[str, str]] = []
    if isinstance(value, dict):
        for key, nested in value.items():
            found.extend(_iter_strings(nested, f"{path}.{key}"))
    elif isinstance(value, list):
        for position, nested in enumerate(value):
            found.extend(_iter_strings(nested, f"{path}[{position}]"))
    elif type(value) is str:
        found.append((path, value))
    return tuple(found)


def find_claim_violations(value: Any) -> list[tuple[str, str]]:
    """Find deterministic medical/performance claims in every string field.

    The mandatory negative disclaimer is removed before scanning, so the
    allowed phrase “不能替代医疗评估或治疗” does not trigger a false positive.
    Negated or otherwise affirmative claims are not silently whitelisted.
    """

    violations: list[tuple[str, str]] = []
    for path, text in _iter_strings(value):
        scrubbed = text.replace(ALLOWED_DISCLAIMER, "")
        for term in BANNED_CLAIM_TERMS:
            if term in scrubbed:
                violations.append((path, term))
    return violations


def _build_item(source: SourceActivity, curation: dict[str, Any]) -> dict[str, Any]:
    required = _required_equipment(curation["equipment"])
    alternative = curation["equipmentAlternative"]
    skip_reason = curation["skipReason"]
    if required:
        require(bool(alternative), f"{source.id} 有必需器材，必须给出替代或明确跳过说明")
        if skip_reason is not None:
            require(
                "先跳过" in alternative,
                f"{source.id} 的替代说明应与 skipReason 一样明确要求跳过",
            )
            require(
                "原表" not in alternative or "先跳过" in alternative,
                f"{source.id} 的跳过说明不应与替代方案冲突",
            )
        else:
            require(
                "先跳过" not in alternative,
                f"{source.id} 的 skipReason 为 null，替代说明不能要求跳过",
            )
            require(
                "原表" in alternative or "降阶" in alternative,
                f"{source.id} 无可跳过原因，替代说明必须依据原表降阶/安全边界",
            )
    else:
        require(
            skip_reason is None,
            f"{source.id} 没有必需器材，不应要求跳过",
        )
        require(
            alternative.startswith("不需要替代："),
            f"{source.id} 没有必需器材，equipmentAlternative 应明确写“不需要替代：…”",
        )

    require(
        curation["soundLevel"] in source.sound_raw,
        f"{source.id} 的 soundLevel 应取自原文声音摘要：{curation['soundLevel']!r} 不在 {source.sound_raw!r} 中",
    )

    return {
        "id": source.id,
        "version": 1,
        "status": "reviewed",
        "title": source.title,
        "ageBand": source.age_band,
        "estimatedMinutes": MINUTES_BY_AGE[source.age_band],
        "icon": curation["icon"],
        "primaryCoordination": source.primary,
        "secondaryCoordination": list(source.secondary),
        "fmsTags": list(source.fms_tags),
        "equipment": list(curation["equipment"]),
        "equipmentAlternative": curation["equipmentAlternative"],
        "skipReason": skip_reason,
        "lengthMeters": source.length_meters,
        "widthMeters": source.width_meters,
        "soundLevel": curation["soundLevel"],
        "screenRequired": False,
        "requiresJump": curation["requiresJump"],
        "howToPlay": source.how_to_play,
        "steps": list(curation["steps"]),
        "lowerStep": source.lower_step,
        "progressStep": source.progress_step,
        "safety": source.safety,
        "stopConditions": STOP_CONDITIONS,
        "evidenceLabel": EVIDENCE_LABELS[source.primary],
        "designLabel": DESIGN_LABEL,
        "evidenceBoundary": EVIDENCE_BOUNDARIES[source.primary],
        "canSolo": curation["canSolo"],
        "canWithFamily": True,
        "sourceRefs": list(curation["sourceRefs"]),
        "fmsPrimary": source.fms_tags[0],
        "materialsLicense": MATERIALS_LICENSE,
        "reviewNote": REVIEW_NOTE,
    }


def check_pack_invariants(pack: dict[str, Any]) -> None:
    """Content invariants enforced by the build (the verifier checks more)."""

    require(tuple(pack) == TOP_LEVEL_FIELDS, "数据包顶层字段或顺序不符合契约")
    activities = pack["activities"]
    require(type(activities) is list and len(activities) == 30, "activities 应为 30 项数组")
    require(
        [activity["id"] for activity in activities] == list(EXPECTED_IDS),
        "活动 ID 应连续为 KF-CO-01..30",
    )

    for activity in activities:
        label = activity["id"]
        require(tuple(activity) == ACTIVITY_FIELDS, f"{label} 字段或顺序不符合契约")
        require(activity["version"] == 1 and type(activity["version"]) is int, f"{label}.version 应为整数 1")
        require(activity["status"] == "reviewed", f"{label}.status 应为 reviewed")
        require(activity["ageBand"] in AGE_BANDS, f"{label}.ageBand 不合法")
        require(
            activity["estimatedMinutes"] == MINUTES_BY_AGE[activity["ageBand"]],
            f"{label}.estimatedMinutes 与年龄组不符",
        )
        require(activity["screenRequired"] is False, f"{label}.screenRequired 应为 false")
        require(type(activity["requiresJump"]) is bool, f"{label}.requiresJump 应为布尔值")
        require(2 <= len(activity["steps"]) <= 4, f"{label}.steps 应为 2–4 条")
        require(activity["canWithFamily"] is True, f"{label}.canWithFamily 应为 true")
        require(activity["fmsPrimary"] == activity["fmsTags"][0], f"{label}.fmsPrimary 应等于首个 FMS 标签")

    age_counts = {
        age: sum(activity["ageBand"] == age for activity in activities)
        for age in AGE_BANDS
    }
    require(age_counts == EXPECTED_AGE_COUNTS, f"年龄组数量异常：{age_counts!r}")

    for age in AGE_BANDS:
        aged = [activity for activity in activities if activity["ageBand"] == age]
        covered = {tag for activity in aged for tag in activity["fmsTags"]}
        require(covered == ALLOWED_FMS, f"{age} 的 FMS 覆盖不完整：{sorted(covered)}")
        solo_count = sum(activity["canSolo"] is True for activity in aged)
        require(solo_count >= 4, f"{age} 可独立完成的活动不足 4 项：{solo_count}")

    primary_codes = {activity["primaryCoordination"] for activity in activities}
    all_codes = primary_codes | {
        code
        for activity in activities
        for code in activity["secondaryCoordination"]
    }
    require(
        all_codes == ALLOWED_COORDINATION,
        f"协调目标应覆盖 C1..C7，实际：{sorted(all_codes)}",
    )
    require(
        primary_codes == ALLOWED_COORDINATION,
        f"C1..C7 均应至少作为一次主目标出现，实际：{sorted(primary_codes)}",
    )

    for activity in activities:
        label = activity["id"]
        primary = activity["primaryCoordination"]
        require(
            activity["evidenceLabel"] == EVIDENCE_LABELS[primary],
            f"{label}.evidenceLabel 与主目标 {primary} 不匹配",
        )
        require(
            activity["evidenceBoundary"] == EVIDENCE_BOUNDARIES[primary],
            f"{label}.evidenceBoundary 与主目标 {primary} 不匹配",
        )
        require(bool(activity["sourceRefs"]), f"{label}.sourceRefs 不能为空")

    violations = find_claim_violations(pack)
    require(not violations, f"出现禁止的确定性/医疗效果用语：{violations!r}")


def build_pack(
    doc_text: str | None = None,
    overrides: dict[str, dict[str, Any]] | None = None,
) -> dict[str, Any]:
    """Return the complete pack as an ordered Python dictionary."""

    if doc_text is None:
        doc_text = DOC_PATH.read_text(encoding="utf-8")
    if overrides is None:
        overrides = load_overrides()
    sources = parse_source_document(doc_text)
    require(
        set(overrides) == {source.id for source in sources},
        "overrides 的 ID 必须与 Markdown 活动表完全一致",
    )

    activities = [
        _build_item(source, overrides[source.id])
        for source in sources
    ]
    pack = {
        "schemaVersion": SCHEMA_VERSION,
        "packVersion": PACK_VERSION,
        "reviewStatus": REVIEW_STATUS,
        "reviewer": REVIEWER,
        "reviewDate": REVIEW_DATE,
        "validUntil": VALID_UNTIL,
        "note": PACK_NOTE,
        "activities": activities,
    }
    check_pack_invariants(pack)
    return pack


def serialize_pack(pack: dict[str, Any]) -> str:
    """Canonical serialization: UTF-8, non-ASCII retained, stable indentation."""

    return json.dumps(pack, ensure_ascii=False, indent=2, sort_keys=False) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="只检查现有 JSON 是否与当前 Markdown 和人审表确定性一致，不写文件",
    )
    args = parser.parse_args(argv)

    try:
        pack = build_pack()
        serialized = serialize_pack(pack)
    except (PackError, OSError, json.JSONDecodeError) as exc:
        print(f"构建失败：{exc}", file=sys.stderr)
        return 1

    if args.check:
        try:
            current = OUTPUT_PATH.read_text(encoding="utf-8")
        except OSError as exc:
            print(f"构建检查失败：无法读取 {OUTPUT_PATH}：{exc}", file=sys.stderr)
            return 1
        if current != serialized:
            print(
                f"构建检查失败：{OUTPUT_PATH} 不是当前源文档与人审表的确定性输出；"
                "请运行 python tool/build_activity_pack.py",
                file=sys.stderr,
            )
            return 1
        print(f"构建检查通过：{OUTPUT_PATH} 与确定性重建结果完全一致（30 项）。")
        return 0

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    with OUTPUT_PATH.open("w", encoding="utf-8", newline="\n") as handle:
        handle.write(serialized)
    print(
        f"已生成 {OUTPUT_PATH}：{len(pack['activities'])} 项，"
        f"packVersion={pack['packVersion']}，reviewStatus={pack['reviewStatus']}。"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
