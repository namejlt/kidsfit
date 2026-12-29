#!/usr/bin/env python3
"""Verify the reviewed KidsFit coordination activity pack.

Run from the repository root:
    python tool/verify_activity_pack.py

The verifier checks the strict schema, source fidelity, coverage, equipment
and solo decisions, evidence labels, prohibited claims, and deterministic
reproducibility.  It exits 0 only when every assertion passes.
"""

from __future__ import annotations

import json
import re
import sys
from collections import Counter, defaultdict
from datetime import date
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
if str(Path(__file__).resolve().parent) not in sys.path:
    sys.path.insert(0, str(Path(__file__).resolve().parent))

import build_activity_pack as builder  # noqa: E402


PACK_PATH = ROOT / "kidsfit_app" / "assets" / "content" / "activities.json"
DOC_PATH = ROOT / "docs" / "COORDINATION-ACTIVITY-LIBRARY.md"

SCHEMA_VERSION = 1
PACK_VERSION = "2026-12-29.1"
REVIEW_STATUS = "owner_approved"
REVIEWER = "项目负责人（用户确认，非临床审查）"
REVIEW_DATE = "2026-12-29"
VALID_UNTIL = "2027-12-28"
REQUIRED_DISCLAIMER = "运动建议不能替代医疗评估或治疗"
EXPECTED_PACK_NOTE = (
    "运动建议不能替代医疗评估或治疗。本数据由项目负责人确认，"
    "但不是临床审查；各项来源引用是通用证据或设计依据锚点，"
    "不代表该游戏的特异性效果或个体效果保证。请按孩子当天状态选择活动，"
    "特殊健康状况请先咨询专业人员。"
)

AGE_BANDS = ("3-5", "6-8", "9-12")
MINUTES_BY_AGE = {"3-5": 4, "6-8": 5, "9-12": 6}
EXPECTED_AGE_COUNTS = {"3-5": 10, "6-8": 10, "9-12": 10}
EXPECTED_IDS = [f"KF-CO-{number:02d}" for number in range(1, 31)]
COORDINATION_CODES = ("C1", "C2", "C3", "C4", "C5", "C6", "C7")
FMS_TAGS = ("移动", "稳定", "操控")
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

TOP_LEVEL_FIELDS = [
    "schemaVersion",
    "packVersion",
    "reviewStatus",
    "reviewer",
    "reviewDate",
    "validUntil",
    "note",
    "activities",
]
ACTIVITY_FIELDS = [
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
]

EVIDENCE_LABEL_BY_PRIMARY = {
    "C1": "综述支持（存在异质性与局限）",
    "C2": "综述支持（存在异质性与局限）",
    "C3": "综述支持（存在异质性与局限）",
    "C4": "综述支持（存在异质性与局限）",
    "C5": "有限证据/研究阶段",
    "C6": "经验性设计（直接证据不足）",
    "C7": "经验性设计（直接证据不足）",
}
EVIDENCE_BOUNDARY_BY_PRIMARY = {
    "C1": "儿童基本动作技能干预有系统综述与Meta分析支持，但研究存在异质性和局限，不等于本游戏或个体效果保证",
    "C2": "儿童基本动作技能干预有系统综述与Meta分析支持，但研究存在异质性和局限，不等于本游戏或个体效果保证",
    "C3": "儿童基本动作技能干预有系统综述与Meta分析支持，但研究存在异质性和局限，不等于本游戏或个体效果保证",
    "C4": "儿童基本动作技能干预有系统综述与Meta分析支持，但研究存在异质性和局限，不等于本游戏或个体效果保证",
    "C5": "节奏同步、节拍与动作协调的训练有初步研究，但具体游戏规则和迁移仍未充分验证",
    "C6": "反应转换训练的研究有限，本游戏为经验性设计",
    "C7": "动作计划/问题解决类游戏的具体规则与迁移缺少直接验证",
}

# Human-review decisions intentionally pinned so data edits cannot silently
# change the reviewed progression, safety substitute, or solo judgment.
EXPECTED_REQUIRED_EQUIPMENT_IDS = {
    "KF-CO-03",
    "KF-CO-04",
    "KF-CO-05",
    "KF-CO-06",
    "KF-CO-07",
    "KF-CO-09",
    "KF-CO-11",
    "KF-CO-12",
    "KF-CO-14",
    "KF-CO-15",
    "KF-CO-16",
    "KF-CO-17",
    "KF-CO-19",
    "KF-CO-21",
    "KF-CO-22",
    "KF-CO-23",
    "KF-CO-24",
    "KF-CO-25",
    "KF-CO-26",
    "KF-CO-28",
    "KF-CO-30",
}
SAFE_REQUIRED_SUBSTITUTION_IDS = {"KF-CO-09", "KF-CO-19", "KF-CO-22"}
EXPECTED_NON_SOLO_IDS = {
    "KF-CO-04",
    "KF-CO-14",
    "KF-CO-18",
    "KF-CO-19",
    "KF-CO-24",
    "KF-CO-29",
}
EXPECTED_JUMP_REQUIRED_IDS = {"KF-CO-22"}

ID_RE = re.compile(r"KF-CO-(?:0[1-9]|[12]\d|30)")
ICON_RE = re.compile(r"[a-z][a-z0-9_]*")
CODE_RE = re.compile(r"C[1-7]")
ANCHOR_REF_RE = re.compile(
    r"docs/COORDINATION-ACTIVITY-LIBRARY\.md §2、§7（[^（）]+）"
)
RHYTHM_REF = "听觉节奏与动作同步研究（如 2024 年 DCD 风险儿童小样本研究）"
GENERIC_EVIDENCE_REFS = (
    "Logan 等（2012）儿童动作技能干预 meta 分析",
    "Morgan 等（2013）青少年基本动作技能干预系统综述/meta 分析",
    "Wick 等（2017）托幼基本动作技能干预系统综述/meta 分析",
    "Gebel 等（2018）儿童青少年平衡训练 meta 分析",
)


class VerificationError(AssertionError):
    """A failed verifier assertion with a user-readable message."""


def check(condition: bool, message: str) -> None:
    if not condition:
        raise VerificationError(message)


def is_exact_type(value: Any, expected: type) -> bool:
    return type(value) is expected


def require_string(value: Any, label: str) -> str:
    check(is_exact_type(value, str), f"{label} 必须是 string")
    check(bool(value.strip()), f"{label} 不能为空字符串")
    return value


def require_string_list(
    value: Any,
    label: str,
    *,
    minimum: int = 0,
    maximum: int | None = None,
) -> list[str]:
    check(is_exact_type(value, list), f"{label} 必须是 string[]")
    check(len(value) >= minimum, f"{label} 至少应有 {minimum} 项")
    if maximum is not None:
        check(len(value) <= maximum, f"{label} 最多允许 {maximum} 项")
    for index, entry in enumerate(value):
        require_string(entry, f"{label}[{index}]")
    check(len(set(value)) == len(value), f"{label} 不应有重复值")
    return value


def require_clean_text(value: Any, label: str) -> str:
    text = require_string(value, label)
    check("\n" not in text and "\r" not in text, f"{label} 含未清理的换行")
    check("<br" not in text.lower(), f"{label} 含未清理的 <br> 标记")
    return text


def require_positive_int(value: Any, label: str) -> int:
    check(is_exact_type(value, int), f"{label} 必须是整数")
    check(value > 0, f"{label} 必须大于 0")
    return value


def load_pack_text() -> tuple[str, dict[str, Any]]:
    raw = PACK_PATH.read_bytes()
    check(not raw.startswith(b"\xef\xbb\xbf"), "activities.json 不应带 UTF-8 BOM")
    try:
        text = raw.decode("utf-8")
    except UnicodeDecodeError as exc:
        raise VerificationError(f"activities.json 不是合法 UTF-8：{exc}") from exc
    try:
        packed = json.loads(text)
    except json.JSONDecodeError as exc:
        raise VerificationError(f"activities.json 不是合法 JSON：{exc}") from exc
    check(is_exact_type(packed, dict), "activities.json 顶层必须是对象")
    return text, packed


def validate_top_level(pack: dict[str, Any]) -> None:
    check(
        list(pack) == TOP_LEVEL_FIELDS,
        f"顶层字段或顺序不符合契约：期望 {TOP_LEVEL_FIELDS}，实际 {list(pack)}",
    )
    check(
        is_exact_type(pack["schemaVersion"], int) and pack["schemaVersion"] == SCHEMA_VERSION,
        "schemaVersion 必须是整数 1",
    )
    check(pack["packVersion"] == PACK_VERSION, f"packVersion 必须为 {PACK_VERSION}")
    check(pack["reviewStatus"] == REVIEW_STATUS, f"reviewStatus 必须为 {REVIEW_STATUS}")
    check(pack["reviewer"] == REVIEWER, f"reviewer 必须为 {REVIEWER}")
    check(pack["reviewDate"] == REVIEW_DATE, f"reviewDate 必须为 {REVIEW_DATE}")
    check(pack["validUntil"] == VALID_UNTIL, f"validUntil 必须为 {VALID_UNTIL}")
    try:
        reviewed = date.fromisoformat(pack["reviewDate"])
        valid_until = date.fromisoformat(pack["validUntil"])
    except (TypeError, ValueError) as exc:
        raise VerificationError(f"reviewDate/validUntil 不是 ISO 日期：{exc}") from exc
    check(valid_until > reviewed, "validUntil 必须晚于 reviewDate")
    check(pack["note"] == EXPECTED_PACK_NOTE, "顶层 note 与规定免责声明/边界说明不一致")
    check(pack["note"].startswith(REQUIRED_DISCLAIMER), "顶层 note 缺少强制免责声明")
    check("非临床" in pack["note"] or "不是临床审查" in pack["note"], "顶层 note 应说明不是临床审查")
    check("不代表该游戏的特异性效果或个体效果保证" in pack["note"], "顶层 note 应限制为通用证据锚点")
    check(is_exact_type(pack["activities"], list), "activities 必须是数组")
    check(len(pack["activities"]) == 30, f"activities 应有 30 项，实际 {len(pack['activities'])} 项")


def validate_item_schema(item: Any, position: int) -> None:
    prefix = f"activities[{position}]"
    check(is_exact_type(item, dict), f"{prefix} 必须是对象")
    activity_id = require_string(item.get("id"), f"{prefix}.id")
    check(ID_RE.fullmatch(activity_id) is not None, f"{prefix}.id 不合法：{activity_id!r}")
    prefix = activity_id
    check(
        list(item) == ACTIVITY_FIELDS,
        f"{prefix} 字段或顺序不符合契约：缺少 {[key for key in ACTIVITY_FIELDS if key not in item]}，"
        f"多出 {[key for key in item if key not in ACTIVITY_FIELDS]}",
    )

    check(is_exact_type(item["version"], int) and item["version"] == 1, f"{prefix}.version 必须是整数 1")
    check(item["status"] == "reviewed", f"{prefix}.status 必须是 reviewed")
    require_clean_text(item["title"], f"{prefix}.title")
    check(item["ageBand"] in AGE_BANDS, f"{prefix}.ageBand 必须是 3-5/6-8/9-12")
    require_positive_int(item["estimatedMinutes"], f"{prefix}.estimatedMinutes")
    icon = require_string(item["icon"], f"{prefix}.icon")
    check(ICON_RE.fullmatch(icon) is not None, f"{prefix}.icon 应为 snake_case Material 图标名")
    check(item["primaryCoordination"] in COORDINATION_CODES, f"{prefix}.primaryCoordination 不合法")
    secondary = require_string_list(item["secondaryCoordination"], f"{prefix}.secondaryCoordination")
    check(all(CODE_RE.fullmatch(code) is not None for code in secondary), f"{prefix}.secondaryCoordination 应由 C1..C7 组成")
    check(item["primaryCoordination"] not in secondary, f"{prefix} 主目标不应重复出现在辅目标中")
    tags = require_string_list(item["fmsTags"], f"{prefix}.fmsTags", minimum=1, maximum=3)
    check(all(tag in FMS_TAGS for tag in tags), f"{prefix}.fmsTags 只能含 移动/稳定/操控")
    equipment = require_string_list(item["equipment"], f"{prefix}.equipment", minimum=1, maximum=6)
    for index, entry in enumerate(equipment):
        require_clean_text(entry, f"{prefix}.equipment[{index}]")
    check("无器材" not in equipment or equipment == ["无器材"], f"{prefix}.equipment 不应把“无器材”和其他器材混列")
    require_clean_text(item["equipmentAlternative"], f"{prefix}.equipmentAlternative")
    check(
        item["skipReason"] is None or is_exact_type(item["skipReason"], str),
        f"{prefix}.skipReason 必须是 string 或 null",
    )
    if item["skipReason"] is not None:
        require_clean_text(item["skipReason"], f"{prefix}.skipReason")
    length = item["lengthMeters"]
    width = item["widthMeters"]
    check(length is None or (is_exact_type(length, int) and length > 0), f"{prefix}.lengthMeters 必须是正整数或 null")
    check(width is None or (is_exact_type(width, int) and width > 0), f"{prefix}.widthMeters 必须是正整数或 null")
    check((length is None) == (width is None), f"{prefix} 长宽应同时为 null 或同时为正整数")
    require_string(item["soundLevel"], f"{prefix}.soundLevel")
    check(is_exact_type(item["screenRequired"], bool) and item["screenRequired"] is False, f"{prefix}.screenRequired 必须是 false")
    check(is_exact_type(item["requiresJump"], bool), f"{prefix}.requiresJump 必须是 boolean")
    require_clean_text(item["howToPlay"], f"{prefix}.howToPlay")
    steps = require_string_list(item["steps"], f"{prefix}.steps", minimum=2, maximum=4)
    for index, step in enumerate(steps):
        require_clean_text(step, f"{prefix}.steps[{index}]")
    require_clean_text(item["lowerStep"], f"{prefix}.lowerStep")
    require_clean_text(item["progressStep"], f"{prefix}.progressStep")
    require_string(item["safety"], f"{prefix}.safety")
    check(item["stopConditions"] == STOP_CONDITIONS, f"{prefix}.stopConditions 与固定停止文本不一致")
    primary = item["primaryCoordination"]
    check(item["evidenceLabel"] == EVIDENCE_LABEL_BY_PRIMARY[primary], f"{prefix}.evidenceLabel 与主目标 {primary} 的映射不符")
    check(item["designLabel"] == DESIGN_LABEL, f"{prefix}.designLabel 与固定值不一致")
    check(item["evidenceBoundary"] == EVIDENCE_BOUNDARY_BY_PRIMARY[primary], f"{prefix}.evidenceBoundary 与主目标 {primary} 的映射不符")
    check(is_exact_type(item["canSolo"], bool), f"{prefix}.canSolo 必须是 boolean")
    check(is_exact_type(item["canWithFamily"], bool) and item["canWithFamily"] is True, f"{prefix}.canWithFamily 必须全为 true")
    require_string_list(item["sourceRefs"], f"{prefix}.sourceRefs", minimum=1)
    for index, ref in enumerate(item["sourceRefs"]):
        require_clean_text(ref, f"{prefix}.sourceRefs[{index}]")
    check(item["fmsPrimary"] == tags[0], f"{prefix}.fmsPrimary 必须等于 fmsTags[0]")
    check(item["materialsLicense"] == MATERIALS_LICENSE, f"{prefix}.materialsLicense 与固定许可说明不一致")
    check(item["reviewNote"] == REVIEW_NOTE, f"{prefix}.reviewNote 与固定审核说明不一致")


def validate_schema(pack: dict[str, Any]) -> None:
    validate_top_level(pack)
    for position, item in enumerate(pack["activities"]):
        validate_item_schema(item, position)


def validate_source_fidelity(pack: dict[str, Any]) -> tuple[str, list[builder.SourceActivity]]:
    doc_text = DOC_PATH.read_text(encoding="utf-8")
    try:
        sources = builder.parse_source_document(doc_text)
    except builder.PackError as exc:
        raise VerificationError(f"从 Markdown 源文档解析失败：{exc}") from exc
    check(len(sources) == 30, f"源 Markdown 应解析出 30 项，实际 {len(sources)} 项")
    source_by_id = {source.id: source for source in sources}
    check(list(source_by_id) == EXPECTED_IDS, "源 Markdown 的活动 ID 不是连续的 KF-CO-01..30")

    items = pack["activities"]
    check([item["id"] for item in items] == EXPECTED_IDS, "JSON 活动 ID 应连续为 KF-CO-01..30 且顺序一致")
    for item in items:
        activity_id = item["id"]
        source = source_by_id[activity_id]
        check(item["title"] == source.title, f"{activity_id}.title 与原文不一致")
        check(item["ageBand"] == source.age_band, f"{activity_id}.ageBand 与源表年龄组不一致")
        check(item["primaryCoordination"] == source.primary, f"{activity_id}.primaryCoordination 与源表主目标不一致")
        check(item["secondaryCoordination"] == list(source.secondary), f"{activity_id}.secondaryCoordination 与源表辅目标不一致")
        check(item["fmsTags"] == list(source.fms_tags), f"{activity_id}.fmsTags 与 §4.4 FMS 映射不一致")
        check(item["fmsPrimary"] == source.fms_tags[0], f"{activity_id}.fmsPrimary 应为原映射首标签")
        check(item["howToPlay"] == source.how_to_play, f"{activity_id}.howToPlay 没有逐字保留原版玩法")
        check(item["lowerStep"] == source.lower_step, f"{activity_id}.lowerStep 与降阶箭头左侧文本不一致")
        check(item["progressStep"] == source.progress_step, f"{activity_id}.progressStep 与进阶箭头右侧文本不一致")
        check(item["safety"] == source.safety, f"{activity_id}.safety 没有完整保留原安全与适配文本")
        check(
            (item["lengthMeters"], item["widthMeters"])
            == (source.length_meters, source.width_meters),
            f"{activity_id} 的场地长宽与原文解析结果不一致（不推测尺寸）",
        )
        check(
            item["soundLevel"] in source.sound_raw,
            f"{activity_id}.soundLevel 应来自原文声音摘要：{item['soundLevel']!r} 不在 {source.sound_raw!r} 中",
        )
        for field in ("title", "howToPlay", "lowerStep", "progressStep", "safety"):
            check("<br" not in item[field].lower(), f"{activity_id}.{field} 未清理 <br>")
            check("\n" not in item[field] and "\r" not in item[field], f"{activity_id}.{field} 未清理表格换行")
    return doc_text, sources


def validate_coverage(pack: dict[str, Any]) -> dict[str, Any]:
    items = pack["activities"]
    age_counts = Counter(item["ageBand"] for item in items)
    check(dict(age_counts) == EXPECTED_AGE_COUNTS, f"年龄组数量应为各 10 项，实际 {dict(age_counts)}")
    for item in items:
        check(
            item["estimatedMinutes"] == MINUTES_BY_AGE[item["ageBand"]] and is_exact_type(item["estimatedMinutes"], int),
            f"{item['id']}.estimatedMinutes 应为 {MINUTES_BY_AGE[item['ageBand']]}（{item['ageBand']}）",
        )

    fms_by_age: dict[str, set[str]] = defaultdict(set)
    solo_by_age: dict[str, list[str]] = defaultdict(list)
    for item in items:
        fms_by_age[item["ageBand"]].update(item["fmsTags"])
        if item["canSolo"]:
            solo_by_age[item["ageBand"]].append(item["id"])
    for age in AGE_BANDS:
        check(fms_by_age[age] == set(FMS_TAGS), f"{age} 年龄组 FMS 应覆盖 移动/稳定/操控，实际 {sorted(fms_by_age[age])}")
        check(len(solo_by_age[age]) >= 4, f"{age} 年龄组 canSolo=true 不足 4 项，实际 {len(solo_by_age[age])} 项")
        time_values = {item["estimatedMinutes"] for item in items if item["ageBand"] == age}
        check(time_values == {MINUTES_BY_AGE[age]}, f"{age} 年龄组 estimatedMinutes 应统一为 {MINUTES_BY_AGE[age]}")

    primary_codes = {item["primaryCoordination"] for item in items}
    all_codes = primary_codes | {code for item in items for code in item["secondaryCoordination"]}
    check(primary_codes == set(COORDINATION_CODES), f"C1..C7 应各至少作为一次主目标出现，实际 {sorted(primary_codes)}")
    check(all_codes == set(COORDINATION_CODES), f"主辅目标并集应覆盖 C1..C7，实际 {sorted(all_codes)}")

    actual_non_solo = {item["id"] for item in items if not item["canSolo"]}
    check(
        actual_non_solo == EXPECTED_NON_SOLO_IDS,
        f"canSolo=false 的人审集合与预期不符：实际 {sorted(actual_non_solo)}，预期 {sorted(EXPECTED_NON_SOLO_IDS)}",
    )
    jump_required = {item["id"] for item in items if item["requiresJump"]}
    check(
        jump_required == EXPECTED_JUMP_REQUIRED_IDS,
        f"requiresJump=true 应仅标记原版必须有跳跃的活动：实际 {sorted(jump_required)}，预期 {sorted(EXPECTED_JUMP_REQUIRED_IDS)}",
    )
    return {
        "age_counts": dict(age_counts),
        "solo_by_age": {age: len(solo_by_age[age]) for age in AGE_BANDS},
        "primary_counts": dict(Counter(item["primaryCoordination"] for item in items)),
        "jump_required": sorted(jump_required),
    }


def validate_evidence(pack: dict[str, Any], doc_text: str) -> dict[str, Any]:
    items = pack["activities"]
    label_counts: Counter[str] = Counter()
    for item in items:
        primary = item["primaryCoordination"]
        check(
            item["evidenceLabel"] == EVIDENCE_LABEL_BY_PRIMARY[primary],
            f"{item['id']} 的 evidenceLabel 与主目标 {primary} 映射不符",
        )
        check(
            item["evidenceBoundary"] == EVIDENCE_BOUNDARY_BY_PRIMARY[primary],
            f"{item['id']} 的 evidenceBoundary 与主目标 {primary} 映射不符",
        )
        label_counts[item["evidenceLabel"]] += 1

        refs = item["sourceRefs"]
        check(len(refs) >= 1, f"{item['id']}.sourceRefs 不能为空")
        for ref in refs:
            is_in_doc = ref in doc_text
            is_anchor = ANCHOR_REF_RE.fullmatch(ref) is not None
            check(
                is_in_doc or is_anchor,
                f"{item['id']} 的来源引用既不是文档中的证据标签，也不是允许的通用设计锚点：{ref!r}",
            )
            if is_anchor:
                check(
                    ref.startswith("docs/COORDINATION-ACTIVITY-LIBRARY.md §2、§7（"),
                    f"{item['id']} 的设计锚点格式不合法：{ref!r}",
                )
        if primary in {"C1", "C2", "C3", "C4"}:
            check(
                any(ref in GENERIC_EVIDENCE_REFS for ref in refs),
                f"{item['id']}（主目标 {primary}）应引用通用系统综述/Meta 分析证据标签",
            )
        elif primary == "C5":
            check(RHYTHM_REF in refs, f"{item['id']}（主目标 C5）应引用文档中的节奏/动作同步研究标签")
        elif primary in {"C6", "C7"}:
            check(
                any(ANCHOR_REF_RE.fullmatch(ref) for ref in refs),
                f"{item['id']}（主目标 {primary}）应引用经验性设计的通用锚点，不应假称有直接游戏疗效证据",
            )
    return {"label_counts": dict(label_counts)}


def validate_equipment_decisions(pack: dict[str, Any]) -> dict[str, Any]:
    items = pack["activities"]
    required_ids: set[str] = set()
    skipped: list[str] = []
    safe_substitute: list[str] = []
    no_required: list[str] = []
    for item in items:
        activity_id = item["id"]
        equipment = item["equipment"]
        required = [
            entry
            for entry in equipment
            if entry != "无器材" and "可选" not in entry
        ]
        alternative = item["equipmentAlternative"]
        skip_reason = item["skipReason"]
        if required:
            required_ids.add(activity_id)
            check(
                alternative.strip() != "",
                f"{activity_id} 有必需器材，必须有安全替代或明确的跳过说明",
            )
            check(
                skip_reason is None or skip_reason.startswith(SKIP_PREFIX),
                f"{activity_id}.skipReason 应从“{SKIP_PREFIX}”开头或为 null",
            )
            if skip_reason is None:
                check(
                    activity_id in SAFE_REQUIRED_SUBSTITUTION_IDS,
                    f"{activity_id} 有必需器材且没有 skipReason；只有经人审确认有安全替代的 "
                    f"{sorted(SAFE_REQUIRED_SUBSTITUTION_IDS)} 可这样写",
                )
                check("先跳过" not in alternative, f"{activity_id} 的 skipReason=null 但替代说明却要求跳过")
                check(
                    "原表" in alternative or "降阶" in alternative,
                    f"{activity_id} 的安全替代必须引用原表降阶或安全边界依据",
                )
                safe_substitute.append(activity_id)
            else:
                check(
                    activity_id not in SAFE_REQUIRED_SUBSTITUTION_IDS,
                    f"{activity_id} 已人审确认有安全替代，不应要求跳过",
                )
                check("先跳过" in alternative, f"{activity_id} 的 equipmentAlternative 必须同步说明先跳过")
                skipped.append(activity_id)
        else:
            check(skip_reason is None, f"{activity_id} 没有必需器材，不应要求跳过")
            check(
                alternative.startswith("不需要替代："),
                f"{activity_id} 没有必需器材，equipmentAlternative 应写“不需要替代：…”",
            )
            no_required.append(activity_id)

    check(
        required_ids == EXPECTED_REQUIRED_EQUIPMENT_IDS,
        f"必需器材项的人审集合不符：实际 {sorted(required_ids)}，预期 {sorted(EXPECTED_REQUIRED_EQUIPMENT_IDS)}",
    )
    check(
        set(safe_substitute) == SAFE_REQUIRED_SUBSTITUTION_IDS,
        f"有必需器材但可安全替代的集合不符：实际 {sorted(safe_substitute)}",
    )
    check(
        set(skipped) == EXPECTED_REQUIRED_EQUIPMENT_IDS - SAFE_REQUIRED_SUBSTITUTION_IDS,
        f"应跳过集合不符：实际 {sorted(skipped)}",
    )
    optional_only = [item["id"] for item in items if item["id"] in no_required and "无器材" not in item["equipment"]]
    return {
        "required_count": len(required_ids),
        "safe_substitute": sorted(safe_substitute),
        "skipped_count": len(skipped),
        "no_required_count": len(no_required),
        "optional_only": optional_only,
    }


def validate_claims(pack: dict[str, Any]) -> None:
    violations = builder.find_claim_violations(pack)
    check(
        not violations,
        "发现禁止的确定性医疗/效果用语或保证性表述（强制免责声明已先剔除）："
        + "; ".join(f"{path} -> {term}" for path, term in violations),
    )
    # Explicit smoke checks ensure the scanner is live and that the permitted
    # negative disclaimer itself is not flagged.
    check(
        not builder.find_claim_violations({"note": "运动建议不能替代医疗评估或治疗。"}),
        "禁用词扫描器误伤强制阴性免责声明",
    )
    for probe in ("治愈", "治疗必", "保证提高", "健康分", "协调性评分"):
        check(
            bool(builder.find_claim_violations({"probe": probe})),
            f"禁用词扫描器未检出探针：{probe}",
        )


def validate_deterministic_rebuild(
    pack: dict[str, Any], text: str, doc_text: str
) -> None:
    try:
        expected = builder.build_pack(doc_text=doc_text)
        expected_text = builder.serialize_pack(expected)
    except builder.PackError as exc:
        raise VerificationError(f"用当前 Markdown 和人审覆盖表重建失败：{exc}") from exc
    check(
        pack == expected,
        "activities.json 与当前 Markdown + tool/activity_overrides.json 的确定性重建结果不一致",
    )
    check(
        text == expected_text,
        "activities.json 的序列化不是确定性输出（请运行 python tool/build_activity_pack.py 重新生成）",
    )
    check(
        expected_text.endswith("\n") and not expected_text.endswith("\n\n"),
        "确定性 JSON 应以单个换行结尾",
    )


def verify() -> dict[str, Any]:
    text, pack = load_pack_text()
    validate_schema(pack)
    doc_text, _sources = validate_source_fidelity(pack)
    coverage = validate_coverage(pack)
    evidence = validate_evidence(pack, doc_text)
    equipment = validate_equipment_decisions(pack)
    validate_claims(pack)
    validate_deterministic_rebuild(pack, text, doc_text)
    return {"coverage": coverage, "evidence": evidence, "equipment": equipment}


def main() -> int:
    try:
        report = verify()
    except (VerificationError, builder.PackError, OSError, json.JSONDecodeError) as exc:
        print(f"活动数据包校验失败：{exc}", file=sys.stderr)
        return 1

    coverage = report["coverage"]
    evidence = report["evidence"]
    equipment = report["equipment"]
    print("活动数据包校验通过")
    print(
        f"顶层契约：schemaVersion={SCHEMA_VERSION}，packVersion={PACK_VERSION}，"
        f"reviewStatus={REVIEW_STATUS}，reviewer={REVIEWER}，"
        f"reviewDate={REVIEW_DATE}，validUntil={VALID_UNTIL}"
    )
    print(f"字段契约：顶层 {len(TOP_LEVEL_FIELDS)} 个字段/活动 {len(ACTIVITY_FIELDS)} 个字段均精确匹配且顺序一致")
    print(
        "数量：30 项，ID 连续 KF-CO-01..30；年龄组 "
        + "，".join(f"{age}={coverage['age_counts'][age]}" for age in AGE_BANDS)
    )
    print(
        "分钟/独立完成："
        + "；".join(
            f"{age} 组 {MINUTES_BY_AGE[age]} 分钟、canSolo=true {coverage['solo_by_age'][age]}/10"
            for age in AGE_BANDS
        )
        + "（每个年龄组均 >=4）"
    )
    print(
        "FMS：每个年龄组均覆盖 移动/稳定/操控；"
        "主目标分布 " + "、".join(f"{code}={coverage['primary_counts'][code]}" for code in COORDINATION_CODES)
    )
    print(
        "证据标签："
        + "；".join(f"{label}={count}" for label, count in evidence["label_counts"].items())
        + "；sourceRefs 全部非空、去重且可追溯到源文档证据标签或通用设计锚点"
    )
    print(
        f"器材人审：必需器材 {equipment['required_count']} 项；其中安全替代 {len(equipment['safe_substitute'])} 项 "
        f"{'/'.join(equipment['safe_substitute'])}，明确跳过 {equipment['skipped_count']} 项；"
        f"无必需器材 {equipment['no_required_count']} 项（仅可选器材 {len(equipment['optional_only'])} 项，其余为无器材）"
    )
    print(
        f"canSolo=false：{len(EXPECTED_NON_SOLO_IDS)} 项 "
        + "/".join(sorted(EXPECTED_NON_SOLO_IDS))
        + "；canWithFamily 全部为 true；requiresJump=true："
        + "/".join(coverage["jump_required"])
    )
    print("安全/效果词扫描：0 命中；固定停止语、designLabel、materialsLicense、reviewNote 与映射均符合契约")
    print("确定性重建：当前 Markdown + tool/activity_overrides.json 与 activities.json 逐字节一致")
    print("结论：全部断言通过，退出码 0")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
