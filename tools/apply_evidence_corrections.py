"""Apply the 2027-01-01 evidence-audit corrections to the 24 added activities.

The changes are idempotent. They concern evidence wording, age applicability and
source URLs only; game steps and safety limits are intentionally untouched.
Run with ``--sync-harmony`` to copy the corrected Flutter asset into the
harmony preview's rawfile directory as well.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "kidsfit_app" / "assets" / "content" / "activities.json"
HARMONY = ROOT / "harmony" / "entry" / "src" / "main" / "resources" / "rawfile" / "activities.json"

WHO2020 = "WHO《Guidelines on physical activity and sedentary behaviour》(2020)：https://www.who.int/publications/i/item/9789240015128"
WHO2019 = "WHO《Guidelines on physical activity, sedentary behaviour and sleep for children under 5 years of age》(2019)：https://www.who.int/publications/i/item/9789241550536"
HHS2 = "美国 HHS《Physical Activity Guidelines for Americans》第 2 版：https://odphp.health.gov/sites/default/files/2019-09/Physical_Activity_Guidelines_2nd_edition.pdf"
SHAPE = "SHAPE America《National PE Standards》与基本动作技能教学重点：https://www.shapeamerica.org/standards/pe/"
NHS518 = "英国 NHS《Physical activity guidelines for children and young people》：https://www.nhs.uk/live-well/exercise/physical-activity-guidelines-children-and-young-people/"
NHS_UNDER5 = "英国 NHS《Physical activity guidelines for children under 5 years》：https://www.nhs.uk/live-well/exercise/physical-activity-guidelines-children-under-five-years/"
AAP = "美国儿科学会 HealthyChildren.org《Encouraging Your Child to be Physically Active》：https://www.healthychildren.org/English/healthy-living/fitness/Pages/Encouraging-Your-Child-to-be-Physically-Active.aspx"

OLD_HHS = "https://health.gov/our-work/nutrition-physical-activity/physical-activity-guidelines/current-guidelines"
OLD_NHS = "https://www.nhs.uk/live-well/exercise/physical-activity-guidelines-for-children-and-young-people/"

GUIDE_CONTEXT = "指南/教学标准间接支持（非单项疗效验证）"
GUIDE = "专业指南支持（非单项疗效验证）"
EMPIRICAL = "经验性设计（直接证据不足）"

# (evidenceLabel, designLabel, evidenceBoundary, sourceRefs)
FIXES = {
    "KF-CO-31": (
        GUIDE_CONTEXT,
        "具体游戏规则：项目原创改编；平衡与基本动作技能练习：参照 WHO 幼儿活动建议与 SHAPE America 基本动作技能教学标准。",
        "WHO 2019 鼓励 3–4 岁儿童每天进行多种强度的身体活动；SHAPE America 将平衡列为基本动作技能学习内容。以上是一般活动与教学背景，不是单脚站能提高某项成绩的疗效证据。",
        [WHO2019, SHAPE],
    ),
    "KF-CO-32": (
        GUIDE_CONTEXT,
        "具体游戏规则：项目原创改编；爬行等基本移动技能：参照 WHO 幼儿活动建议与 SHAPE America 基本动作技能教学标准。",
        "爬行是幼儿基本动作学习的一部分；WHO 2019 鼓励多样化身体活动，但不能据此声称本游戏可治疗发育问题，它不是发育筛查或治疗方案。",
        [WHO2019, SHAPE],
    ),
    "KF-CO-33": (
        GUIDE_CONTEXT,
        "具体游戏规则：项目原创改编；物体控制技能（滚球、方向控制）：参照 SHAPE America 基本动作技能教学标准；活动背景为 HHS 3–5 岁主动游戏建议。",
        "练习滚球方向有教学合理性；指南与教学标准只提供一般背景，不能据此保证手眼协调分数或学习表现提升。",
        [SHAPE, HHS2],
    ),
    "KF-CO-34": (
        EMPIRICAL,
        "节拍模仿与动作转换：项目经验性设计；3–5 岁多样身体活动背景参照 WHO 2019 一般建议。",
        "跟节拍拍手是常见早期律动活动，对特定认知或协调结果的直接效果证据不足；WHO 只提供一般身体活动背景。",
        [WHO2019, SHAPE],
    ),
    "KF-CO-35": (
        EMPIRICAL,
        "听信号反应与空间定向：项目经验性设计；幼儿活动多样性背景参照 WHO 2019 一般建议。",
        "听觉信号游戏属经验性设计，不能声称能提高注意力或听觉分辨力的诊断性效果；WHO 不提供该游戏的疗效推荐。",
        [WHO2019, SHAPE],
    ),
    "KF-CO-36": (
        EMPIRICAL,
        "小推车推墙：项目将温和抗阻改编成游戏的实施设计；3–5 岁以游戏化、短时、多样为宜（WHO 2019）。",
        "WHO（5–17 岁）和 HHS（6–17 岁）建议每周至少 3 天肌肉骨骼强化；3–4 岁尚无单独的每周抗阻剂量标准。本游戏只做低剂量尝试，不是该年龄段的指南剂量推荐。",
        [WHO2019, WHO2020, HHS2, SHAPE],
    ),
    "KF-CO-37": (
        "有限证据/研究阶段",
        "温和活动度与呼吸放松：依据儿童运动教学中的常见做法；直接效果证据有限。",
        "轻柔活动可能带来短时舒适感，但不能替代物理治疗或治疗疼痛、脊柱问题；NHS 幼儿活动页只作一般身体活动背景，未推荐本拉伸游戏治疗任何疾病。",
        [NHS_UNDER5, SHAPE],
    ),
    "KF-CO-38": (
        EMPIRICAL,
        "亲子互动与物体控制合作：项目经验性设计；幼儿身体活动多样性背景参照 WHO 2019 一般建议。",
        "共同游戏可能促进亲子互动，但对特定动作技能的独立效果证据有限；WHO 只提供一般身体活动背景，不是合作游戏的特异疗效证据。",
        [WHO2019, SHAPE],
    ),
    "KF-CO-39": (
        GUIDE_CONTEXT,
        "基本动作技能：动态平衡与姿势控制；参照 SHAPE America 动作技能教学标准，一般身体活动背景参照 WHO。",
        "窄线行走可练习动态平衡，但不能预测或保证运动成绩、注意力或跌倒风险下降。",
        [SHAPE, WHO2020],
    ),
    "KF-CO-40": (
        GUIDE_CONTEXT,
        "基本动作技能：侧向移动与身体控制；参照 SHAPE America 动作技能教学标准，一般身体活动背景参照 WHO。",
        "身体活动指南支持发展多种移动技能；侧向走对特定运动表现的效果仍需专项训练证据，本游戏属于教学背景而非疗效证明。",
        [SHAPE, WHO2020],
    ),
    "KF-CO-41": (
        GUIDE_CONTEXT,
        "物体控制技能：双手过头抛；参照 SHAPE America 动作技能教学标准，一般身体活动背景参照 WHO。",
        "抛接练习属于技能学习，不等于能提高学业成绩；投远距离和准确度需要长期练习。",
        [SHAPE, WHO2020],
    ),
    "KF-CO-44": (
        GUIDE,
        "游戏化自重抗阻：依据 WHO（5–17 岁）与 HHS（6–17 岁）每周至少 3 天肌肉骨骼强化活动建议。",
        "WHO（5–17 岁）和 HHS（6–17 岁）建议每周至少 3 天肌肉骨骼强化；本游戏是低剂量入门尝试，不是体能测试或处方。",
        [WHO2020, HHS2],
    ),
    "KF-CO-45": (
        "有限证据/研究阶段",
        "温和活动度、呼吸与放松：常见儿童身体活动教学组成；直接疗效证据有限。",
        "拉伸可带来短时舒适与活动范围变化，但延长拉伸或矫正姿势的承诺证据不足；NHS 页面仅作一般活动背景，不能证明本动作的疗效。",
        [NHS518, SHAPE],
    ),
    "KF-CO-47": (
        GUIDE_CONTEXT,
        "单脚静态与动态平衡、双侧协调：参照 SHAPE America 动作技能教学标准，一般身体活动背景参照 WHO。",
        "单脚平衡是基本动作技能练习，不能替代平衡功能评估或前庭康复。",
        [SHAPE, WHO2020],
    ),
    "KF-CO-48": (
        GUIDE_CONTEXT,
        "基本动作技能：双脚向前跳跃与缓冲落地；参照 SHAPE America 动作技能教学标准，一般身体活动背景参照 WHO。",
        "跳跃练习有助动作技能学习；弹跳对骨密度的效果需要规律、适度且足量的训练证据，本游戏为兴趣体验，不能保证骨密度或运动表现提升。",
        [SHAPE, WHO2020],
    ),
    "KF-CO-49": (
        GUIDE_CONTEXT,
        "物体控制技能：双手抛接、反弹球追踪；参照 SHAPE America 动作技能教学标准，一般身体活动背景参照 WHO。",
        "抛接技能可教学，但对视觉、专注或学业成绩的迁移效果不应夸大。",
        [SHAPE, WHO2020],
    ),
    "KF-CO-51": (
        GUIDE_CONTEXT,
        "方向变换、减速与再加速：基本动作技能与敏捷性教学常见组成；作为一般活动与教学背景，非专项疗效方案。",
        "变向快走可练习动作控制；对运动表现或预防运动损伤的效果需要具体训练剂量和人群证据，本游戏不是训练处方。",
        [SHAPE, WHO2020],
    ),
    "KF-CO-52": (
        GUIDE,
        "自重力量与核心稳定：依据 WHO（5–17 岁）与 HHS（6–17 岁）每周至少 3 天肌肉骨骼强化活动建议。",
        "臀桥是常见基础力量练习，可作为学龄儿童肌骨强化活动的低剂量组成，但具体次数和效果需个体化；本游戏不是康复处方。",
        [WHO2020, HHS2],
    ),
    "KF-CO-53": (
        "有限证据/研究阶段",
        "缓慢呼吸与放松：儿童身体活动中的常见低强度环节，属项目实施设计；WHO/NHS 只作一般活动背景，未将该练习列为治疗推荐。",
        "呼吸放松可能带来短时平静感，但正念呼吸对儿童焦虑或睡眠障碍的治疗效果尚未确立。WHO 与 NHS 的儿童活动摘要未推荐本呼吸游戏治疗焦虑或改善睡眠，不应替代专业治疗。",
        [NHS518, WHO2020],
    ),
}

NOTE = (
    "运动建议不能替代医疗评估或治疗。本数据由项目负责人确认，不是临床或专业团队审查。"
    "动作参考 WHO、美国 HHS、英国 NHS、SHAPE America 与美国儿科学会的公开指南、教学标准或科普资料，"
    "仅作一般活动量、活动类型与技能学习范围的背景，由项目按年龄与安全原则改编；"
    "这些来源不代表对每个自编游戏的单项疗效验证或具名专家签核。"
    "请按孩子当天状态选择活动，特殊健康状况请先咨询专业人员。"
)


def correct_pack(data: dict) -> None:
    by_id = {item["id"]: item for item in data["activities"]}
    for activity_id, (label, design, boundary, refs) in FIXES.items():
        if activity_id not in by_id:
            raise SystemExit(f"expected activity {activity_id} in the 54-item pack")
        item = by_id[activity_id]
        item["evidenceLabel"] = label
        item["designLabel"] = design
        item["evidenceBoundary"] = boundary
        item["sourceRefs"] = refs
    # These two redirects are valid, but cite the current canonical pages.
    for item in data["activities"]:
        if int(item["id"].removeprefix("KF-CO-")) >= 31:
            item["sourceRefs"] = [
                ref.replace(OLD_HHS, HHS2.split("：", 1)[1]).replace(
                    OLD_NHS, NHS518.split("：", 1)[1]
                )
                for ref in item["sourceRefs"]
            ]
    data["note"] = NOTE


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--sync-harmony", action="store_true")
    args = parser.parse_args()
    data = json.loads(APP.read_text(encoding="utf-8"))
    correct_pack(data)
    APP.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"corrected {len(FIXES)} evidence entries in {APP.relative_to(ROOT)}")
    if args.sync_harmony:
        HARMONY.parent.mkdir(parents=True, exist_ok=True)
        HARMONY.write_bytes(APP.read_bytes())
        print(f"synced {HARMONY.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
