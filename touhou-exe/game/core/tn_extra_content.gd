class_name TnExtraContent
extends RefCounted
## Explicit Extra campaign. Frozen main content is never modified.
const EXTENSION = "tn-extra-team-campaign-1"
const PHASE_LIMIT_MS = 1000000 # 180 seconds at unchanged global pacing.
const TURN_LIMIT = 167
const TIMING = {"difficultyScale":{"easy":1.125,"normal":1.0,"hard":0.82,"lunatic":0.76},"midbossPeriodMs":65000,"singleBodyPeriodMs":76000,"twoBodyPeriodMs":110000,"fourBodyPeriodMs":160000,"firstBaseMs":50000,"firstStrideMs":22000}
const ENCOUNTERS = [
  {
    "id": "extra_reimu",
    "name": "道中 · 博丽灵梦（真）",
    "title": "请巫女出门",
    "description": "魔理沙与荷取共同说服真正的灵梦，四手全部到10破符。",
    "units": [
      {
        "id": "extra_reimu",
        "character": "reimu",
        "name": "博丽灵梦（真）",
        "goal": 10,
        "hands": [
          1,
          1
        ]
      }
    ],
    "spells": [
      {
        "id": "extra-reimu-0",
        "kind": "nonspell",
        "name": "非符",
        "description": "全队四手各到10击破；敌方每个身体双手到10扣一残。无特殊效果，按本段固定起点重新开始。",
        "mechanic": "none",
        "mechanics": [
          "none"
        ],
        "playerStart": [
          1,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          }
        ],
        "enemyStarts": [
          [
            1,
            2
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-reimu-1",
        "kind": "spell",
        "name": "灵符「梦想封印」",
        "description": "全队四手各到10击破；敌方每个身体双手到10扣一残。先预告一只己方手，两式后仅此手未封存数字归0，再喘息两式；封存则空放，不转射。",
        "mechanic": "memoryLaser",
        "mechanics": [
          "memoryLaser"
        ],
        "playerStart": [
          2,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              3,
              4
            ]
          }
        ],
        "enemyStarts": [
          [
            2,
            3
          ]
        ],
        "unitCount": 1,
        "extraRules": {
          "laserName": "梦想封印"
        },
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
        "id": "extra-reimu-2",
        "kind": "nonspell",
        "name": "非符",
        "description": "全队四手各到10击破；敌方每个身体双手到10扣一残。无特殊效果，按本段固定起点重新开始。",
        "mechanic": "none",
        "mechanics": [
          "none"
        ],
        "playerStart": [
          1,
          3
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              3
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              4
            ]
          }
        ],
        "enemyStarts": [
          [
            2,
            3
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-reimu-3",
        "kind": "spell",
        "name": "梦符「二重结界」",
        "description": "全队四手各到10击破；敌方每个身体双手到10扣一残。敌方持续免疫普通反向改写；仍可借数，BOMB可破封。",
        "mechanic": "extraShield",
        "mechanics": [
          "extraShield"
        ],
        "playerStart": [
          2,
          3
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              1,
              4
            ]
          }
        ],
        "enemyStarts": [
          [
            2,
            4
          ]
        ],
        "unitCount": 1,
        "extraRules": {
          "shieldMode": "permanent"
        },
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
        "id": "extra-reimu-4",
        "kind": "nonspell",
        "name": "非符",
        "description": "全队四手各到10击破；敌方每个身体双手到10扣一残。无特殊效果，按本段固定起点重新开始。",
        "mechanic": "none",
        "mechanics": [
          "none"
        ],
        "playerStart": [
          1,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          }
        ],
        "enemyStarts": [
          [
            3,
            4
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-reimu-5",
        "kind": "spell",
        "name": "「梦想天生」",
        "description": "全队四手各到10击破；敌方每个身体双手到10扣一残。己方落点依全队手序轮转，只允许写标记手；封存自动跳过，反向运算不换落点。每完成第三式，敌方获得一式普通反写护罩；仍可借数和BOMB破封。",
        "mechanic": "maze",
        "mechanics": [
          "maze",
          "extraShield"
        ],
        "playerStart": [
          2,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              3,
              4
            ]
          }
        ],
        "enemyStarts": [
          [
            3,
            5
          ]
        ],
        "unitCount": 1,
        "extraRules": {
          "shieldMode": "pulse"
        },
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      }
    ]
  },
  {
    "id": "extra_robot",
    "name": "Extra Boss · 机器人灵梦",
    "title": "行为采集的终点",
    "description": "真灵梦加入，三人共同管理六手，拆解叠加与强化的采集符式。",
    "units": [
      {
        "id": "extra_robot",
        "character": "robot_reimu",
        "name": "机器人灵梦",
        "goal": 10,
        "hands": [
          1,
          1
        ]
      },
      {
        "id": "extra_robot2",
        "character": "robot_reimu",
        "name": "机器人灵梦·分体1",
        "goal": 10,
        "hands": [
          1,
          1
        ]
      },
      {
        "id": "extra_robot3",
        "character": "robot_reimu",
        "name": "机器人灵梦·分体2",
        "goal": 10,
        "hands": [
          1,
          1
        ]
      },
      {
        "id": "extra_robot4",
        "character": "robot_reimu",
        "name": "机器人灵梦·分体3",
        "goal": 10,
        "hands": [
          1,
          1
        ]
      }
    ],
    "spells": [
      {
        "id": "extra-robot-0",
        "kind": "nonspell",
        "name": "非符",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。无特殊效果，按本段固定起点重新开始。",
        "mechanic": "none",
        "mechanics": [
          "none"
        ],
        "playerStart": [
          1,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              1
            ]
          }
        ],
        "enemyStarts": [
          [
            1,
            2
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-robot-1",
        "kind": "spell",
        "name": "合成「夜中鸟·完美冻结」",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。每两式一明一暗；暗式只隐藏双方各一只未封存手。每次成功运算后，交替禁用乘法或除法，加减仍可用。",
        "mechanic": "darkness",
        "mechanics": [
          "darkness",
          "freeze"
        ],
        "playerStart": [
          2,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              3,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          }
        ],
        "enemyStarts": [
          [
            1,
            2
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-robot-2",
        "kind": "nonspell",
        "name": "非符",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。无特殊效果，按本段固定起点重新开始。",
        "mechanic": "none",
        "mechanics": [
          "none"
        ],
        "playerStart": [
          1,
          3
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              3
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              2,
              2
            ]
          }
        ],
        "enemyStarts": [
          [
            2,
            3
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-robot-3",
        "kind": "spell",
        "name": "再演「恐怖的回忆·连射」",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。每两式单手瞄准清零，发射后立即预告下一只，仍有完整两式反应时间。每次成功运算后，交替禁用乘法或除法，加减仍可用。",
        "mechanic": "memoryLaser",
        "mechanics": [
          "memoryLaser",
          "freeze"
        ],
        "playerStart": [
          2,
          3
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              1,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              3
            ]
          }
        ],
        "enemyStarts": [
          [
            2,
            3
          ]
        ],
        "unitCount": 1,
        "extraRules": {
          "laserCycle": 2
        },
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
        "id": "extra-robot-4",
        "kind": "nonspell",
        "name": "非符",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。无特殊效果，按本段固定起点重新开始。",
        "mechanic": "none",
        "mechanics": [
          "none"
        ],
        "playerStart": [
          1,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              1
            ]
          }
        ],
        "enemyStarts": [
          [
            3,
            4
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-robot-5",
        "kind": "spell",
        "name": "合成「无意识的恋之迷宫」",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。每第三次有效运算由无意识接管，替换为一个随机合法双向算式。己方落点依全队手序轮转，只允许写标记手；封存自动跳过，反向运算不换落点。",
        "mechanic": "unconscious",
        "mechanics": [
          "unconscious",
          "maze"
        ],
        "playerStart": [
          2,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              3,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          }
        ],
        "enemyStarts": [
          [
            3,
            4
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-robot-6",
        "kind": "nonspell",
        "name": "非符",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。无特殊效果，按本段固定起点重新开始。",
        "mechanic": "none",
        "mechanics": [
          "none"
        ],
        "playerStart": [
          1,
          3
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              3
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              2,
              2
            ]
          }
        ],
        "enemyStarts": [
          [
            2,
            4
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-robot-7",
        "kind": "spell",
        "name": "合成「刹那的永恒」",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。奇数次敌方行动后公开下次三式时停预告；逐条绑定数字，失效空放，敌方双手达标即停。每完成第三式，敌方获得一式普通反写护罩；仍可借数和BOMB破封。",
        "mechanic": "sakuyaForecast",
        "mechanics": [
          "sakuyaForecast",
          "extraShield"
        ],
        "playerStart": [
          2,
          3
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              1,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              3
            ]
          }
        ],
        "enemyStarts": [
          [
            2,
            4
          ]
        ],
        "unitCount": 1,
        "extraRules": {
          "forecastUnit": "extra_robot",
          "forecastCount": 3,
          "shieldMode": "pulse"
        },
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
        "id": "extra-robot-8",
        "kind": "nonspell",
        "name": "非符",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。无特殊效果，按本段固定起点重新开始。",
        "mechanic": "none",
        "mechanics": [
          "none"
        ],
        "playerStart": [
          1,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              1
            ]
          }
        ],
        "enemyStarts": [
          [
            2,
            6
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-robot-9",
        "kind": "spell",
        "name": "合成「八云的交换法则」",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。额外借数按8、16、24每成功一式轮换。两个身体互换预告的未封存数字，每一式触发；任一封存则该次空放。",
        "mechanic": "boundary",
        "mechanics": [
          "boundary",
          "gapSwap"
        ],
        "playerStart": [
          2,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              3,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          }
        ],
        "enemyStarts": [
          [
            2,
            6
          ],
          [
            3,
            5
          ]
        ],
        "unitCount": 2,
        "extraRules": {
          "gapEvery": 1
        },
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
        "id": "extra-robot-10",
        "kind": "nonspell",
        "name": "非符",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。无特殊效果，按本段固定起点重新开始。",
        "mechanic": "none",
        "mechanics": [
          "none"
        ],
        "playerStart": [
          1,
          3
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              3
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              2,
              2
            ]
          }
        ],
        "enemyStarts": [
          [
            1,
            3
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-robot-11",
        "kind": "spell",
        "name": "再演「四重存在·回声回廊」",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。展开四体；本式借过的身体下一式成为不可借的虚影，其他三体仍可用。己方落点依全队手序轮转，只允许写标记手；封存自动跳过，反向运算不换落点。",
        "mechanic": "cloneEcho",
        "mechanics": [
          "cloneEcho",
          "maze"
        ],
        "playerStart": [
          2,
          3
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              1,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              3
            ]
          }
        ],
        "enemyStarts": [
          [
            1,
            3
          ],
          [
            2,
            4
          ],
          [
            3,
            5
          ],
          [
            4,
            6
          ]
        ],
        "unitCount": 4,
        "extraRules": {},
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
        "id": "extra-robot-12",
        "kind": "nonspell",
        "name": "非符",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。无特殊效果，按本段固定起点重新开始。",
        "mechanic": "none",
        "mechanics": [
          "none"
        ],
        "playerStart": [
          1,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              1
            ]
          }
        ],
        "enemyStarts": [
          [
            3,
            6
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-robot-13",
        "kind": "spell",
        "name": "合成「冻结的莱瓦汀」",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。每两式将预告的一只敌方手归0；封存则空放，不能临时换目标。每次成功运算后，交替禁用乘法或除法，加减仍可用。",
        "mechanic": "laevatein",
        "mechanics": [
          "laevatein",
          "freeze"
        ],
        "playerStart": [
          2,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              3,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          }
        ],
        "enemyStarts": [
          [
            3,
            6
          ]
        ],
        "unitCount": 1,
        "extraRules": {
          "swordEvery": 2
        },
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
        "id": "extra-robot-14",
        "kind": "nonspell",
        "name": "非符",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。无特殊效果，按本段固定起点重新开始。",
        "mechanic": "none",
        "mechanics": [
          "none"
        ],
        "playerStart": [
          1,
          3
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              3
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              2,
              2
            ]
          }
        ],
        "enemyStarts": [
          [
            4,
            5
          ]
        ],
        "unitCount": 1,
        "extraRules": {},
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
        "id": "extra-robot-15",
        "kind": "spell",
        "name": "合成「读心与无意识」",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。每两式单手瞄准清零，发射后立即预告下一只，仍有完整两式反应时间。每第三次有效运算由无意识接管，替换为一个随机合法双向算式。",
        "mechanic": "memoryLaser",
        "mechanics": [
          "memoryLaser",
          "unconscious"
        ],
        "playerStart": [
          2,
          3
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              1,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              3
            ]
          }
        ],
        "enemyStarts": [
          [
            4,
            5
          ]
        ],
        "unitCount": 1,
        "extraRules": {
          "laserCycle": 2
        },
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
        "id": "extra-robot-16",
        "kind": "spell",
        "name": "再演「495年的循环迷宫」",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。每两式将双方仍等于预告数值的未封存手归0，并立即公开下一次锁定值。己方落点依全队手序轮转，只允许写标记手；封存自动跳过，反向运算不换落点。",
        "mechanic": "ripple",
        "mechanics": [
          "ripple",
          "maze"
        ],
        "playerStart": [
          1,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              2,
              3
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              1
            ]
          }
        ],
        "enemyStarts": [
          [
            2,
            6
          ]
        ],
        "unitCount": 1,
        "extraRules": {
          "rippleCycle": 2
        },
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
        "id": "extra-robot-17",
        "kind": "spell",
        "name": "终式「东方凑十录」",
        "description": "全队六手各到10击破；敌方每个身体双手到10扣一残。额外借数按8、16、24每成功一式轮换。每两式单手瞄准清零，发射后立即预告下一只，仍有完整两式反应时间。每两式将双方仍等于预告数值的未封存手归0，并立即公开下一次锁定值。",
        "mechanic": "boundary",
        "mechanics": [
          "boundary",
          "memoryLaser",
          "ripple"
        ],
        "playerStart": [
          2,
          2
        ],
        "playerUnits": [
          {
            "id": "marisa",
            "character": "marisa",
            "name": "雾雨魔理沙",
            "goal": 10,
            "hands": [
              2,
              2
            ]
          },
          {
            "id": "nitori",
            "character": "nitori",
            "name": "河城荷取",
            "goal": 10,
            "hands": [
              3,
              4
            ]
          },
          {
            "id": "reimu",
            "character": "reimu",
            "name": "博丽灵梦（真）",
            "goal": 10,
            "hands": [
              1,
              2
            ]
          }
        ],
        "enemyStarts": [
          [
            1,
            4
          ]
        ],
        "unitCount": 1,
        "extraRules": {
          "laserCycle": 2,
          "rippleCycle": 2
        },
        "freezeCycle": [
          [
            "mul"
          ],
          [
            "div"
          ]
        ]
      }
    ]
  }
]

static func enemy_timing(difficulty: String, unit: Dictionary, count: int) -> Dictionary:
	var scale: float = TIMING.difficultyScale.get(difficulty,1.0)
	# Multi-body periods increase so four bodies do not quadruple action pressure.
	var base: int = TIMING.midbossPeriodMs if unit.id == "extra_reimu" else TIMING.singleBodyPeriodMs if count == 1 else TIMING.twoBodyPeriodMs if count == 2 else TIMING.fourBodyPeriodMs
	var index: int = 0 if unit.id in ["extra_robot","extra_reimu"] else int(str(unit.id).right(1))-1
	var period: int = int(round(base*scale))
	var first: int = int(round((TIMING.firstBaseMs+index*TIMING.firstStrideMs)*scale))
	return {"periodMs":period,"firstDelayMs":first,"openingGrace":0}
