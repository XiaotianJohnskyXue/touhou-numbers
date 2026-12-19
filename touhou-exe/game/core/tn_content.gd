class_name TnContent
extends RefCounted

# Frozen TN-0.22.0 content, generated losslessly from baseline/src/content.js.
const VERSION = "TN-0.22.0"

const VERSION_NOTES = [
  "TN-0.22.0概念版：第三至第六关采用可见预告、操作同步触发的新机制；正式EXE、美术、音乐与剧情演出仍待下一阶段制作。",
  "觉的记忆激光只锁定一只手：两式后仅该手未封存数字归0；封存则空放，不改瞄。第2、6、10…式开炮。",
  "恋替换第3、6、9…次有效运算，随机执行一个合法双向算式；不额外行动，提交前仍可使用BOMB。",
  "咲夜预告下一次双式，绑定失效则飞刀落空；永琳另符提供自身永久护罩与咲夜一式护罩。",
  "八云一家目标仍全部8；加入预告交换与指定式神借数，保留8→16→24境界借数。",
  "芙兰四符分别为轮换分身借数、预告剑击、左右交替落点、指定数字波纹；不再四符重复同一来源消耗。",
  "所有原定人物起点、目标、手数、13段非符与13张符卡、3❤与BOMB规则、独立冷却和单槽暂存保持。",
  "暗幕、冻结、境界及新增操作机制只随成功运算推进；等待、BOMB、失败、暂存编辑不推进，实际暂存执行计一次。",
  "新版本使用独立存档，旧存档保留但不自动迁移；旧源码保存在archive/v21。",
  "本次验证机制与交互，不沿用旧版本通关率。原作符卡名与本作数字效果分开记录。"
]

const RULES = {
  "maxValue": 30,
  "turnLimit": 60,
  "maxLives": 3,
  "maxBombs": 3
}

const TIMING = {
  "playerCooldownMs": 3000,
  "minEnemyCooldownMs": 3000,
  "beatMs": 6000,
  "phaseLimitMs": 360000,
  "baseCooldownMs": {
    "rumia": 18000,
    "cirno": 32000,
    "utsuho": 48000,
    "satori": 42000,
    "koishi": 28000,
    "sakuya": 24000,
    "eirin": 36000,
    "chen": 30000,
    "ran": 45000,
    "yukari": 60000,
    "flandre": 48000
  },
  "firstOffsetsMs": {
    "rumia": 0
  },
  "firstDelaysMs": {
    "cirno": 16000,
    "utsuho": 24000,
    "satori": 14000,
    "koishi": 21000,
    "sakuya": 12000,
    "eirin": 18000,
    "chen": 15000,
    "ran": 20000,
    "yukari": 25000,
    "flandre1": 18000,
    "flandre2": 30000,
    "flandre3": 42000,
    "flandre4": 54000
  }
}

const PACING = {
  "speed": 10,
  "durationNumerator": 9,
  "durationDenominator": 5
}

const OPERATIONS = {
  "add": {
    "id": "add",
    "name": "加法",
    "description": "借来数字x，把落点的数字y改为y＋x。"
  },
  "sub": {
    "id": "sub",
    "name": "减法",
    "description": "两数取大减小，将差值写入落点。达到该位置的目标才封存。"
  },
  "mul": {
    "id": "mul",
    "name": "乘法",
    "description": "落点的数字乘以借数。结果须在0～30内且发生变化。"
  },
  "div": {
    "id": "div",
    "name": "除法",
    "description": "两数取大除小，将整数商写入落点。须整除、两数非0且结果变化。"
  }
}

const BOMB = {
  "id": "fantasy-seal",
  "name": "灵符「梦想封印」",
  "originalName": "霊符「夢想封印」",
  "owner": "博丽灵梦",
  "max": 3,
  "initial": 3,
  "description": "准备好后、运算前使用：敌方已封存位置解除封存并归0，目标0的封存位置回到8；未封存数字不变。没有敌方封存位置时不能使用。掉命且存活时补至3枚。",
  "sourceWork": "东方红魔乡",
  "sourceTitle": "THBWiki · 东方红魔乡/机体说明",
  "sourceUrl": "https://thwiki.cc/东方红魔乡/机体说明"
}

const SPELL_REFERENCES = {
  "rumia-s1": {
    "originalName": "夜符「ナイトバード」",
    "spellOwner": "露米娅",
    "sourceWork": "东方红魔乡",
    "sourceTitle": "THBWiki · Night Bird",
    "sourceUrl": "https://www.thwiki.cc/Night_Bird"
  },
  "cirno-s1": {
    "originalName": "凍符「パーフェクトフリーズ」",
    "spellOwner": "琪露诺",
    "sourceWork": "东方红魔乡",
    "sourceTitle": "THBWiki · Perfect Freeze",
    "sourceUrl": "https://thbwiki.cc/Perfect_Freeze"
  },
  "satori-s1": {
    "originalName": "想起「テリブルスーヴニール」",
    "spellOwner": "古明地觉",
    "sourceWork": "东方地灵殿",
    "sourceTitle": "THBWiki · Terrible Souvenir",
    "sourceUrl": "https://thbwiki.cc/Terrible_Souvenir"
  },
  "satori-s2": {
    "originalName": "無意識「弾幕のロールシャッハ」",
    "spellOwner": "古明地恋",
    "sourceWork": "东方地灵殿",
    "sourceTitle": "THBWiki · 弹幕的墨迹测验",
    "sourceUrl": "https://thwiki.cc/弹幕的墨迹测验"
  },
  "sakuya-s1": {
    "originalName": "「咲夜の世界」",
    "spellOwner": "十六夜咲夜",
    "sourceWork": "东方萃梦想",
    "sourceTitle": "THBWiki · 咲夜的世界",
    "sourceUrl": "https://thwiki.cc/咲夜的世界"
  },
  "sakuya-s2": {
    "originalName": "禁薬「蓬莱の薬」",
    "spellOwner": "八意永琳",
    "sourceWork": "东方永夜抄",
    "sourceTitle": "THBWiki · 蓬莱之药",
    "sourceUrl": "https://thbwiki.cc/蓬莱之药"
  },
  "yakumo-s1": {
    "originalName": "境符「四重結界」",
    "spellOwner": "八云紫",
    "sourceWork": "东方萃梦想",
    "sourceTitle": "THBWiki · 四重结界",
    "sourceUrl": "https://thbwiki.cc/四重结界"
  },
  "yakumo-s2": {
    "originalName": "式神「八雲藍」",
    "spellOwner": "八云紫",
    "sourceWork": "东方妖妖梦",
    "sourceTitle": "THBWiki · 八云蓝（符卡）",
    "sourceUrl": "https://thwiki.cc/八云蓝（符卡）"
  },
  "yakumo-s3": {
    "originalName": "式神「八雲藍&橙」",
    "spellOwner": "八云紫",
    "sourceWork": "东方凭依华",
    "sourceTitle": "THBWiki · 东方凭依华/八云紫",
    "sourceUrl": "https://thwiki.cc/东方凭依华/八云紫"
  },
  "flandre-s1": {
    "originalName": "禁忌「フォーオブアカインド」",
    "spellOwner": "芙兰朵露·斯卡蕾特",
    "sourceWork": "东方红魔乡",
    "sourceTitle": "THBWiki · Four of a Kind",
    "sourceUrl": "https://thwiki.cc/Four_of_a_Kind"
  },
  "flandre-s2": {
    "originalName": "禁忌「レーヴァテイン」",
    "spellOwner": "芙兰朵露·斯卡蕾特",
    "sourceWork": "东方红魔乡",
    "sourceTitle": "THBWiki · Laevatein",
    "sourceUrl": "https://thwiki.cc/Laevatein"
  },
  "flandre-s3": {
    "originalName": "禁忌「恋の迷路」",
    "spellOwner": "芙兰朵露·斯卡蕾特",
    "sourceWork": "东方红魔乡",
    "sourceTitle": "THBWiki · 恋之迷宫",
    "sourceUrl": "https://thbwiki.cc/恋之迷宫"
  },
  "flandre-s4": {
    "originalName": "QED「４９５年の波紋」",
    "spellOwner": "芙兰朵露·斯卡蕾特",
    "sourceWork": "东方红魔乡",
    "sourceTitle": "THBWiki · 495年的波纹",
    "sourceUrl": "https://thwiki.cc/495年的波纹"
  }
}

const ENCOUNTERS = [
  {
    "id": "rumia",
    "name": "露米娅",
    "title": "微灯中的十进制",
    "description": "露米娅单人两手，目标10；先普通数式，再展开明暗交替的符卡。",
    "designPurpose": "用单对手和同目标认识操作、单角色达标扣命及非符与符卡差别。",
    "units": [
      {
        "id": "rumia",
        "character": "rumia",
        "name": "露米娅",
        "goal": 10,
        "hands": [
          1,
          1
        ]
      }
    ],
    "spells": [
      {
        "id": "rumia-n1",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          1,
          1
        ],
        "enemyStarts": [
          [
            1,
            1
          ]
        ],
        "purpose": "先用完全公开且无机制的两手棋盘学习借数与落点。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "rumia-s1",
        "kind": "spell",
        "name": "夜符「夜中鸟」",
        "description": "开场明；灵梦每完成一次四则运算切换明暗。暗时双方各隐藏一只未封存手；等待、敌方行动和BOMB不切换。",
        "mechanics": [
          "darkness"
        ],
        "mechanic": "darkness",
        "playerStart": [
          2,
          3
        ],
        "enemyStarts": [
          [
            2,
            4
          ]
        ],
        "purpose": "每隔一次灵梦运算提供完整观察机会，不在思考或拖拽中途随时间切暗。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "夜符「ナイトバード」",
        "spellOwner": "露米娅",
        "sourceWork": "东方红魔乡",
        "sourceTitle": "THBWiki · Night Bird",
        "sourceUrl": "https://www.thwiki.cc/Night_Bird"
      }
    ]
  },
  {
    "id": "cirno",
    "name": "琪露诺与灵乌路空",
    "title": "九与零八的交会",
    "description": "琪露诺两手目标9；空左手目标0、右手目标8。两人分别完成就各自造成失命。",
    "designPurpose": "先学每个位置自己的目标与独立威胁，再加入交替冻结。",
    "units": [
      {
        "id": "cirno",
        "character": "cirno",
        "name": "琪露诺",
        "goal": 9,
        "hands": [
          1,
          3
        ]
      },
      {
        "id": "utsuho",
        "character": "utsuho",
        "name": "灵乌路空",
        "goal": 8,
        "hands": [
          2,
          3
        ],
        "handGoals": [
          0,
          8
        ],
        "handLabels": [
          "左手",
          "右手"
        ]
      }
    ],
    "spells": [
      {
        "id": "cirno-n1",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          1,
          2
        ],
        "enemyStarts": [
          [
            1,
            3
          ],
          [
            2,
            3
          ]
        ],
        "purpose": "明确0只在空左手是目标，并观察任一角色完成即可扣命。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "cirno-s1",
        "kind": "spell",
        "name": "冻符「完美冻结」",
        "description": "开场封乘法；灵梦每次成功运算后交替封乘／封除，加减保持可用。等待、敌方行动和BOMB不切换。",
        "mechanics": [
          "freeze"
        ],
        "mechanic": "freeze",
        "playerStart": [
          2,
          3
        ],
        "enemyStarts": [
          [
            2,
            4
          ],
          [
            3,
            5
          ]
        ],
        "purpose": "每次选择算式时限制稳定，成功运算后再轮换一个被封算符。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "凍符「パーフェクトフリーズ」",
        "spellOwner": "琪露诺",
        "sourceWork": "东方红魔乡",
        "sourceTitle": "THBWiki · Perfect Freeze",
        "sourceUrl": "https://thbwiki.cc/Perfect_Freeze"
      }
    ]
  },
  {
    "id": "satori",
    "name": "古明地觉与古明地恋",
    "title": "第三眼与无意识",
    "description": "觉有左右手和第三眼三个位置，恋仍两手，全部目标5。",
    "designPurpose": "觉的单手预瞄激光与恋的第三式接管分别表现记忆和无意识。",
    "units": [
      {
        "id": "satori",
        "character": "satori",
        "name": "古明地觉",
        "goal": 5,
        "hands": [
          1,
          2,
          3
        ],
        "handLabels": [
          "左手",
          "右手",
          "第三眼"
        ]
      },
      {
        "id": "koishi",
        "character": "koishi",
        "name": "古明地恋",
        "goal": 5,
        "hands": [
          1,
          2
        ]
      }
    ],
    "spells": [
      {
        "id": "satori-n1",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          1,
          2
        ],
        "enemyStarts": [
          [
            1,
            2,
            3
          ],
          [
            1,
            2
          ]
        ],
        "purpose": "先读懂觉三位置与恋两位置，均无额外能力。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "satori-s1",
        "kind": "spell",
        "name": "回忆「恐怖的回忆」",
        "description": "开场锁定灵梦一只未封存手；再运算两次后，仅将被瞄准且仍未封存的手归0。先封存则激光落空，不转射另一手。休息两式后再瞄准。",
        "mechanics": [
          "memoryLaser"
        ],
        "mechanic": "memoryLaser",
        "playerStart": [
          2,
          3
        ],
        "enemyStarts": [
          [
            2,
            3,
            4
          ],
          [
            1,
            3
          ]
        ],
        "purpose": "记忆重现魔理沙的激光；用两次操作预告，让玩家优先保护被瞄准的一手。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "想起「テリブルスーヴニール」",
        "spellOwner": "古明地觉",
        "sourceWork": "东方地灵殿",
        "sourceTitle": "THBWiki · Terrible Souvenir",
        "sourceUrl": "https://thbwiki.cc/Terrible_Souvenir"
      },
      {
        "id": "satori-n2",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          2,
          4
        ],
        "enemyStarts": [
          [
            1,
            3,
            4
          ],
          [
            2,
            4
          ]
        ],
        "purpose": "解除读心，换起点再练习五个位置的进度判断。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "satori-s2",
        "kind": "spell",
        "name": "无意识「弹幕的墨迹测验」",
        "description": "第3、6、9…次有效运算被恋替换为随机合法四则操作，包含双向改写；占用本次操作，不额外加一次。可以在提交前先用BOMB。",
        "mechanics": [
          "unconscious"
        ],
        "mechanic": "unconscious",
        "playerStart": [
          3,
          4
        ],
        "enemyStarts": [
          [
            2,
            4,
            6
          ],
          [
            2,
            3
          ]
        ],
        "purpose": "第三式的接管提前可见；玩家要管理失去一次精确控制的风险，随机操作也可能有利。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "無意識「弾幕のロールシャッハ」",
        "spellOwner": "古明地恋",
        "sourceWork": "东方地灵殿",
        "sourceTitle": "THBWiki · 弹幕的墨迹测验",
        "sourceUrl": "https://thwiki.cc/弹幕的墨迹测验"
      }
    ]
  },
  {
    "id": "sakuya",
    "name": "十六夜咲夜与八意永琳",
    "title": "刻度与不变之数",
    "description": "咲夜目标16，永琳目标8；符卡中分别展现连续行动和不可被普通反向运算改写。",
    "designPurpose": "比较行动次数与改写权限两类限制，并保留非符作为无能力对照。",
    "units": [
      {
        "id": "sakuya",
        "character": "sakuya",
        "name": "十六夜咲夜",
        "goal": 16,
        "hands": [
          3,
          5
        ]
      },
      {
        "id": "eirin",
        "character": "eirin",
        "name": "八意永琳",
        "goal": 8,
        "hands": [
          1,
          3
        ]
      }
    ],
    "spells": [
      {
        "id": "sakuya-n1",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          2,
          2
        ],
        "enemyStarts": [
          [
            3,
            5
          ],
          [
            1,
            3
          ]
        ],
        "purpose": "先学习16与8两种目标，各自按独立冷却行动。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "sakuya-s1",
        "kind": "spell",
        "name": "「咲夜的世界」",
        "description": "咲夜奇数次行动后预告下次的两条算式，偶数次逐条兑现；来源或落点与预告不符则该式落空，不临时换招，达标即停。",
        "mechanics": [
          "sakuyaForecast"
        ],
        "mechanic": "sakuyaForecast",
        "playerStart": [
          3,
          4
        ],
        "enemyStarts": [
          [
            4,
            7
          ],
          [
            2,
            5
          ]
        ],
        "purpose": "把时停双行动变成可观察、可用封存或改数拆解的未来飞刀。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "「咲夜の世界」",
        "spellOwner": "十六夜咲夜",
        "sourceWork": "东方萃梦想",
        "sourceTitle": "THBWiki · 咲夜的世界",
        "sourceUrl": "https://thwiki.cc/咲夜的世界"
      },
      {
        "id": "sakuya-n2",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          3,
          5
        ],
        "enemyStarts": [
          [
            5,
            9
          ],
          [
            3,
            6
          ]
        ],
        "purpose": "回到每人每次激活各一次行动，也重新允许玩家改写永琳。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "sakuya-s2",
        "kind": "spell",
        "name": "禁药「蓬莱之药」",
        "description": "永琳持续免普通反向改写；每3次灵梦运算，给咲夜套持续下一式的护罩。护罩仍允许借数，BOMB照常有效；此符不叠加时停。",
        "mechanics": [
          "medicineShield"
        ],
        "mechanic": "medicineShield",
        "playerStart": [
          4,
          5
        ],
        "enemyStarts": [
          [
            6,
            11
          ],
          [
            2,
            7
          ]
        ],
        "purpose": "用药箭与护罩表现不死药，鼓励护罩前干扰、护罩中推进自己。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "禁薬「蓬莱の薬」",
        "spellOwner": "八意永琳",
        "sourceWork": "东方永夜抄",
        "sourceTitle": "THBWiki · 蓬莱之药",
        "sourceUrl": "https://thbwiki.cc/蓬莱之药"
      }
    ]
  },
  {
    "id": "yakumo",
    "name": "八云一家",
    "title": "八的式神链",
    "description": "橙、蓝、紫目标都是8；符卡引入境界常量与紫→蓝→橙的借数链。",
    "designPurpose": "同目标降低六手读数负担；玩家改写上游数字会影响下游可借来源。",
    "units": [
      {
        "id": "chen",
        "character": "chen",
        "name": "橙",
        "goal": 8,
        "hands": [
          1,
          3
        ]
      },
      {
        "id": "ran",
        "character": "ran",
        "name": "八云蓝",
        "goal": 8,
        "hands": [
          2,
          5
        ]
      },
      {
        "id": "yukari",
        "character": "yukari",
        "name": "八云紫",
        "goal": 8,
        "hands": [
          3,
          7
        ]
      }
    ],
    "spells": [
      {
        "id": "yakumo-n1",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          1,
          3
        ],
        "enemyStarts": [
          [
            1,
            3
          ],
          [
            2,
            5
          ],
          [
            3,
            7
          ]
        ],
        "purpose": "无能力时先认识三个独立完成条件，全部目标统一8。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "yakumo-s1",
        "kind": "spell",
        "name": "境符「四重结界」",
        "description": "每2次灵梦运算后，交换提前连线的两名敌人的未封存数字；任一先封存则空放。保留按操作轮换的8→16→24境界借数，三人目标仍为8。",
        "mechanics": [
          "boundary",
          "gapSwap"
        ],
        "mechanic": "boundary",
        "playerStart": [
          2,
          4
        ],
        "enemyStarts": [
          [
            2,
            5
          ],
          [
            3,
            7
          ],
          [
            5,
            9
          ]
        ],
        "purpose": "玩家可抢借即将转移的数字，或改写它来影响交换后的角色威胁。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "境符「四重結界」",
        "spellOwner": "八云紫",
        "sourceWork": "东方萃梦想",
        "sourceTitle": "THBWiki · 四重结界",
        "sourceUrl": "https://thbwiki.cc/四重结界"
      },
      {
        "id": "yakumo-n2",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          2,
          5
        ],
        "enemyStarts": [
          [
            1,
            5
          ],
          [
            3,
            9
          ],
          [
            5,
            11
          ]
        ],
        "purpose": "撤去境界常量，用普通来源练习逆向改写。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "yakumo-s2",
        "kind": "spell",
        "name": "式神「八云蓝」",
        "description": "蓝在自己的行动时必须借紫提前标出的未封存手，来源失效则借公共1；行动后预告下一次来源，不额外行动。",
        "mechanics": [
          "relayRan"
        ],
        "mechanic": "relayRan",
        "playerStart": [
          3,
          5
        ],
        "enemyStarts": [
          [
            2,
            7
          ],
          [
            5,
            11
          ],
          [
            7,
            13
          ]
        ],
        "purpose": "把可选的隐藏借数偏好改为可见传令，干扰紫会影响蓝。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "式神「八雲藍」",
        "spellOwner": "八云紫",
        "sourceWork": "东方妖妖梦",
        "sourceTitle": "THBWiki · 八云蓝（符卡）",
        "sourceUrl": "https://thwiki.cc/八云蓝（符卡）"
      },
      {
        "id": "yakumo-n3",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          3,
          6
        ],
        "enemyStarts": [
          [
            3,
            9
          ],
          [
            5,
            13
          ],
          [
            7,
            15
          ]
        ],
        "purpose": "再次清除借数链，在新起点上比较普通三人的独立行动。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "yakumo-s3",
        "kind": "spell",
        "name": "式神「八云蓝&橙」",
        "description": "开启紫→蓝→橙指定借数链；每2次灵梦运算后交换预告的两名敌人的未封存数字。保留8→16→24境界借数，三人仍各按独立冷却行动。",
        "mechanics": [
          "boundary",
          "gapSwap",
          "relayFamily"
        ],
        "mechanic": "boundary",
        "playerStart": [
          4,
          6
        ],
        "enemyStarts": [
          [
            5,
            11
          ],
          [
            7,
            15
          ],
          [
            9,
            17
          ]
        ],
        "purpose": "组合已经学会的交换与传令，观察谁先行动并从上游干扰。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "式神「八雲藍&橙」",
        "spellOwner": "八云紫",
        "sourceWork": "东方凭依华",
        "sourceTitle": "THBWiki · 东方凭依华/八云紫",
        "sourceUrl": "https://thwiki.cc/东方凭依华/八云紫"
      }
    ]
  },
  {
    "id": "flandre",
    "name": "芙兰四重存在",
    "title": "四影与四次破符",
    "description": "四个分身每手目标4；任一分身双手完成即可扣命。依次学习虚影、剑击、迷宫与数字波纹。",
    "designPurpose": "保留逐段文化起点，四符分别改变来源、破坏时机、落点路线与指定数值。",
    "units": [
      {
        "id": "flandre1",
        "character": "flandre",
        "name": "芙兰·本体",
        "goal": 4,
        "hands": [
          5,
          7
        ]
      },
      {
        "id": "flandre2",
        "character": "flandre",
        "name": "芙兰·分身一",
        "goal": 4,
        "hands": [
          6,
          9
        ]
      },
      {
        "id": "flandre3",
        "character": "flandre",
        "name": "芙兰·分身二",
        "goal": 4,
        "hands": [
          7,
          11
        ]
      },
      {
        "id": "flandre4",
        "character": "flandre",
        "name": "芙兰·分身三",
        "goal": 4,
        "hands": [
          9,
          13
        ]
      }
    ],
    "spells": [
      {
        "id": "flandre-n1",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          1,
          2
        ],
        "enemyStarts": [
          [
            5,
            7
          ],
          [
            6,
            9
          ],
          [
            7,
            11
          ],
          [
            9,
            13
          ]
        ],
        "purpose": "先看清四个各自计命的分身；没有额外来源消耗。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "flandre-s1",
        "kind": "spell",
        "name": "禁忌「四重存在」",
        "description": "借过数字的分身在下一式成为不可借的虚影；再完成一次运算后恢复。不能连续两次借同一分身，公共1及反向改写仍可使用。",
        "mechanics": [
          "cloneEcho"
        ],
        "mechanic": "cloneEcho",
        "playerStart": [
          2,
          3
        ],
        "enemyStarts": [
          [
            6,
            11
          ],
          [
            7,
            13
          ],
          [
            9,
            14
          ],
          [
            11,
            17
          ]
        ],
        "purpose": "在四个分身间轮换来源，来源不会永久报废。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "禁忌「フォーオブアカインド」",
        "spellOwner": "芙兰朵露·斯卡蕾特",
        "sourceWork": "东方红魔乡",
        "sourceTitle": "THBWiki · Four of a Kind",
        "sourceUrl": "https://thwiki.cc/Four_of_a_Kind"
      },
      {
        "id": "flandre-n2",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          2,
          4
        ],
        "enemyStarts": [
          [
            5,
            9
          ],
          [
            7,
            12
          ],
          [
            11,
            15
          ],
          [
            13,
            17
          ]
        ],
        "purpose": "来源恢复，观察高数可以通过差值或整除怎样回到目标。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "flandre-s2",
        "kind": "spell",
        "name": "禁忌「莱瓦汀」",
        "description": "每3次灵梦运算后，劈碎提前标记的敌方未封存手，使其归0；已封存则剑击落空。",
        "mechanics": [
          "laevatein"
        ],
        "mechanic": "laevatein",
        "playerStart": [
          3,
          4
        ],
        "enemyStarts": [
          [
            7,
            11
          ],
          [
            9,
            13
          ],
          [
            14,
            17
          ],
          [
            15,
            19
          ]
        ],
        "purpose": "抢用即将消失的数字，或利用剑击改变敌方局面；归0不保证削弱敌人。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "禁忌「レーヴァテイン」",
        "spellOwner": "芙兰朵露·斯卡蕾特",
        "sourceWork": "东方红魔乡",
        "sourceTitle": "THBWiki · Laevatein",
        "sourceUrl": "https://thwiki.cc/Laevatein"
      },
      {
        "id": "flandre-n3",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          3,
          5
        ],
        "enemyStarts": [
          [
            6,
            13
          ],
          [
            7,
            15
          ],
          [
            11,
            17
          ],
          [
            14,
            19
          ]
        ],
        "purpose": "保留普通计算对照，重新判断四个分身的接近程度。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "flandre-s3",
        "kind": "spell",
        "name": "禁忌「恋之迷宫」",
        "description": "己方运算落点从左手开始左右交替，已封存手自动跳过；反向改写仍允许，但不会改变下一只己方落点。",
        "mechanics": [
          "maze"
        ],
        "mechanic": "maze",
        "playerStart": [
          4,
          5
        ],
        "enemyStarts": [
          [
            7,
            13
          ],
          [
            9,
            17
          ],
          [
            11,
            19
          ],
          [
            15,
            21
          ]
        ],
        "purpose": "同时规划两只手的运算路线，由发光落点直接指路。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "禁忌「恋の迷路」",
        "spellOwner": "芙兰朵露·斯卡蕾特",
        "sourceWork": "东方红魔乡",
        "sourceTitle": "THBWiki · 恋之迷宫",
        "sourceUrl": "https://thbwiki.cc/恋之迷宫"
      },
      {
        "id": "flandre-n4",
        "kind": "nonspell",
        "name": "非符",
        "description": "普通数式，没有额外机制；达到各位置目标后封存。",
        "mechanics": [
          "none"
        ],
        "mechanic": "none",
        "playerStart": [
          4,
          6
        ],
        "enemyStarts": [
          [
            9,
            14
          ],
          [
            11,
            16
          ],
          [
            13,
            19
          ],
          [
            17,
            23
          ]
        ],
        "purpose": "最终符前再给一个完全无机制的起点组合。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      },
      {
        "id": "flandre-s4",
        "kind": "spell",
        "name": "QED「495年的波纹」",
        "description": "锁定公开的非0、非目标数；两次灵梦运算后，全场仍等于该数的未封存手归0。休息两式再锁数；不追踪位置，不改锁定值，封存始终保留。",
        "mechanics": [
          "ripple"
        ],
        "mechanic": "ripple",
        "playerStart": [
          5,
          6
        ],
        "enemyStarts": [
          [
            7,
            15
          ],
          [
            11,
            19
          ],
          [
            13,
            21
          ],
          [
            17,
            23
          ]
        ],
        "purpose": "逃离危险数字，也可将敌手引到该数利用波纹；末符单独使用波纹，不叠其他三符。",
        "darkStart": 2,
        "darkCycle": 2,
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ],
        "originalName": "QED「４９５年の波紋」",
        "spellOwner": "芙兰朵露·斯卡蕾特",
        "sourceWork": "东方红魔乡",
        "sourceTitle": "THBWiki · 495年的波纹",
        "sourceUrl": "https://thwiki.cc/495年的波纹"
      }
    ]
  }
]

const DIFFICULTIES = {
  "easy": {
    "id": "easy",
    "name": "EASY",
    "openingGrace": 1,
    "clockScale": 1.35,
    "opponentPolicy": "easy",
    "description": "较长冷却；仅露米娅首到点蓄势，多人按公开首次时刻错峰出手；直接推进自己的目标。"
  },
  "normal": {
    "id": "normal",
    "name": "NORMAL",
    "openingGrace": 0,
    "clockScale": 1.2,
    "opponentPolicy": "normal",
    "description": "较充裕的角色冷却；按公开计时预判灵梦下一次己方运算，避免提供直接达标的借数。"
  },
  "hard": {
    "id": "hard",
    "name": "HARD",
    "openingGrace": 0,
    "clockScale": 0.88,
    "opponentPolicy": "hard",
    "description": "冷却缩短；先保证普通推进的防御质量，再防范灵梦双向改写与BOMB。"
  },
  "lunatic": {
    "id": "lunatic",
    "name": "LUNATIC",
    "openingGrace": 0,
    "clockScale": 0.84,
    "opponentPolicy": "lunatic",
    "description": "更短冷却；在HARD基础上，有限预判下一行动窗口的普通推进。"
  }
}

static func to_wall_ms(game_ms: float) -> float:
	return game_ms * float(PACING.durationNumerator) / float(PACING.speed * PACING.durationDenominator)

static func to_game_ms(wall_ms: float) -> float:
	return wall_ms * float(PACING.speed * PACING.durationDenominator) / float(PACING.durationNumerator)

static func enemy_timing(difficulty: String, unit: Dictionary) -> Dictionary:
	if not DIFFICULTIES.has(difficulty):
		return {}
	var config: Dictionary = DIFFICULTIES[difficulty]
	var id: String = str(unit.id)
	var character: String = str(unit.get("character", id))
	var base: float = float(TIMING.baseCooldownMs.get(id, TIMING.baseCooldownMs.get(character, 0)))
	var first: Variant = TIMING.firstDelaysMs.get(id, TIMING.firstDelaysMs.get(character, null))
	var period_ms: int = maxi(int(TIMING.minEnemyCooldownMs), int(floor(base * float(config.clockScale) + 0.5)))
	var first_delay_ms: int
	if first == null:
		var offset: float = float(TIMING.firstOffsetsMs.get(id, TIMING.firstOffsetsMs.get(character, 0)))
		first_delay_ms = period_ms + int(floor(offset * float(config.clockScale) + 0.5))
	else:
		first_delay_ms = int(floor(float(first) * float(config.clockScale) + 0.5))
	return {"periodMs": period_ms, "firstDelayMs": first_delay_ms, "openingGrace": int(config.get("openingGrace", 0)) if first == null else 0}
