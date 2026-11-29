-- Generated from the mobile practice bank. Existing question edits take precedence.
insert into ecosort_private.quiz_questions (id, record, version)
select entry->>'id', entry - 'id' - 'version', (entry->>'version')::integer
from jsonb_array_elements($ecosort_quiz_seed$[
  {
    "id": "visual-banana",
    "kind": "visual",
    "topic": "organics",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Banana peels can break down with other compostable food scraps.",
    "itemId": "banana",
    "tag": "biodegradable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "biodegradable"
    }
  },
  {
    "id": "visual-bottle",
    "kind": "visual",
    "topic": "materials",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "This rigid beverage bottle can be recovered when the local program accepts its plastic type and it is empty and clean.",
    "itemId": "bottle",
    "tag": "recyclable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "recyclable"
    }
  },
  {
    "id": "visual-tissue",
    "kind": "visual",
    "topic": "sorting",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Used tissues contain moisture and other residues that can contaminate clean paper recycling. This depot collects them with residual waste.",
    "itemId": "tissue",
    "tag": "residual",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "residual"
    }
  },
  {
    "id": "visual-battery",
    "kind": "visual",
    "topic": "special",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Batteries can short-circuit in mixed waste, and some can start fires. This depot collects them separately by battery type.",
    "itemId": "battery",
    "tag": "special",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "special"
    }
  },
  {
    "id": "visual-apple",
    "kind": "visual",
    "topic": "organics",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Compost apple cores with other food scraps.",
    "itemId": "apple",
    "tag": "biodegradable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "biodegradable"
    }
  },
  {
    "id": "visual-orange",
    "kind": "visual",
    "topic": "organics",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Citrus peel is organic and breaks down during composting.",
    "itemId": "orange",
    "tag": "biodegradable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "biodegradable"
    }
  },
  {
    "id": "visual-vegetables",
    "kind": "visual",
    "topic": "organics",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Vegetable trimmings can go into compost collection.",
    "itemId": "vegetables",
    "tag": "biodegradable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "biodegradable"
    }
  },
  {
    "id": "visual-leaf",
    "kind": "visual",
    "topic": "organics",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Dry leaves supply carbon in a compost mix.",
    "itemId": "leaf",
    "tag": "biodegradable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "biodegradable"
    }
  },
  {
    "id": "visual-grass",
    "kind": "visual",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Small amounts of untreated grass clippings can be composted.",
    "itemId": "grass",
    "tag": "biodegradable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "biodegradable"
    }
  },
  {
    "id": "visual-eggshell",
    "kind": "visual",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Crushed eggshells can be included in many food-scrap compost systems.",
    "itemId": "eggshell",
    "tag": "biodegradable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "biodegradable"
    }
  },
  {
    "id": "visual-rind",
    "kind": "visual",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Chop fruit rinds for easier composting.",
    "itemId": "rind",
    "tag": "biodegradable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "biodegradable"
    }
  },
  {
    "id": "visual-tea",
    "kind": "visual",
    "topic": "organics",
    "difficulty": 3,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Compost the leaves separately from any plastic-lined bag.",
    "itemId": "tea",
    "tag": "biodegradable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "biodegradable"
    }
  },
  {
    "id": "visual-branch",
    "kind": "visual",
    "topic": "organics",
    "difficulty": 3,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Use the accepted green-waste stream for untreated plant trimmings.",
    "itemId": "branch",
    "tag": "biodegradable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "biodegradable"
    }
  },
  {
    "id": "visual-aluminum",
    "kind": "visual",
    "topic": "materials",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Empty, rinse and send the can to accepted metal recycling.",
    "itemId": "aluminum",
    "tag": "recyclable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "recyclable"
    }
  },
  {
    "id": "visual-cardboard",
    "kind": "visual",
    "topic": "materials",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Keep clean cardboard dry and flatten it for collection.",
    "itemId": "cardboard",
    "tag": "recyclable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "recyclable"
    }
  },
  {
    "id": "visual-newspaper",
    "kind": "visual",
    "topic": "materials",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Clean, dry newspaper can enter paper recycling.",
    "itemId": "newspaper",
    "tag": "recyclable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "recyclable"
    }
  },
  {
    "id": "visual-office-paper",
    "kind": "visual",
    "topic": "materials",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Keep clean paper separate from food and liquids.",
    "itemId": "office-paper",
    "tag": "recyclable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "recyclable"
    }
  },
  {
    "id": "visual-glass-bottle",
    "kind": "visual",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Separate clean bottles where the local glass program accepts them.",
    "itemId": "glass-bottle",
    "tag": "recyclable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "recyclable"
    }
  },
  {
    "id": "visual-jar",
    "kind": "visual",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Empty and rinse the jar. Follow local lid guidance.",
    "itemId": "jar",
    "tag": "recyclable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "recyclable"
    }
  },
  {
    "id": "visual-steel",
    "kind": "visual",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Empty the can for accepted metal collection. Avoid sharp edges.",
    "itemId": "steel",
    "tag": "recyclable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "recyclable"
    }
  },
  {
    "id": "visual-rigid-tub",
    "kind": "visual",
    "topic": "materials",
    "difficulty": 3,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "This clean rigid container is accepted by the depot recycling program.",
    "itemId": "rigid-tub",
    "tag": "recyclable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "recyclable"
    }
  },
  {
    "id": "visual-paper-bag",
    "kind": "visual",
    "topic": "materials",
    "difficulty": 3,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "A clean uncoated paper bag can join the paper stream.",
    "itemId": "paper-bag",
    "tag": "recyclable",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "recyclable"
    }
  },
  {
    "id": "visual-diaper",
    "kind": "visual",
    "topic": "sorting",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Used diapers contain absorbent layers and bodily waste, which make them unsuitable for this depot’s recycling or compost streams.",
    "itemId": "diaper",
    "tag": "residual",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "residual"
    }
  },
  {
    "id": "visual-wrapper",
    "kind": "visual",
    "topic": "sorting",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Mixed thin layers cannot be separated by the depot recycling stream.",
    "itemId": "wrapper",
    "tag": "residual",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "residual"
    }
  },
  {
    "id": "visual-dirty-pouch",
    "kind": "visual",
    "topic": "sorting",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "The food-soiled film is unsuitable for the depot recycling stream.",
    "itemId": "dirty-pouch",
    "tag": "residual",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "residual"
    }
  },
  {
    "id": "visual-pad",
    "kind": "visual",
    "topic": "sorting",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Used sanitary pads contain absorbent layers and bodily waste. This depot collects them with residual waste.",
    "itemId": "pad",
    "tag": "residual",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "residual"
    }
  },
  {
    "id": "visual-sachet",
    "kind": "visual",
    "topic": "sorting",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "The depot cannot separate the bonded layers in this sachet.",
    "itemId": "sachet",
    "tag": "residual",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "residual"
    }
  },
  {
    "id": "visual-mask",
    "kind": "visual",
    "topic": "sorting",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "A used disposable mask combines filter fabric, elastic, and sometimes a nose strip that this depot cannot recycle together.",
    "itemId": "mask",
    "tag": "residual",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "residual"
    }
  },
  {
    "id": "visual-foil-pouch",
    "kind": "visual",
    "topic": "sorting",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "An apparent foil surface does not make bonded packaging metal recycling.",
    "itemId": "foil-pouch",
    "tag": "residual",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "residual"
    }
  },
  {
    "id": "visual-cup",
    "kind": "visual",
    "topic": "sorting",
    "difficulty": 3,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Food residue and the lining make this cup unsuitable for the depot paper stream.",
    "itemId": "cup",
    "tag": "residual",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "residual"
    }
  },
  {
    "id": "visual-foam",
    "kind": "visual",
    "topic": "sorting",
    "difficulty": 3,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "This dirty foam tray is outside the accepted depot recycling stream.",
    "itemId": "foam",
    "tag": "residual",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "residual"
    }
  },
  {
    "id": "visual-phone",
    "kind": "visual",
    "topic": "special",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Phones contain electronic parts and a battery that need a separate electronics collection stream.",
    "itemId": "phone",
    "tag": "special",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "special"
    }
  },
  {
    "id": "visual-tube",
    "kind": "visual",
    "topic": "special",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Keep intact and take it to designated lamp collection.",
    "itemId": "tube",
    "tag": "special",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "special"
    }
  },
  {
    "id": "visual-cable",
    "kind": "visual",
    "topic": "special",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "A charger cable contains metal conductors inside plastic insulation. Electronics collection can recover the metal.",
    "itemId": "cable",
    "tag": "special",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "special"
    }
  },
  {
    "id": "visual-power-bank",
    "kind": "visual",
    "topic": "special",
    "difficulty": 1,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "A power bank contains a rechargeable battery that can ignite if damaged. Use a collection service that accepts damaged devices.",
    "itemId": "power-bank",
    "tag": "special",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "special"
    }
  },
  {
    "id": "visual-circuit",
    "kind": "visual",
    "topic": "special",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Separate circuit boards for electronics recovery.",
    "itemId": "circuit",
    "tag": "special",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "special"
    }
  },
  {
    "id": "visual-charger",
    "kind": "visual",
    "topic": "special",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Chargers belong in this depot’s electronics collection stream.",
    "itemId": "charger",
    "tag": "special",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "special"
    }
  },
  {
    "id": "visual-bulb",
    "kind": "visual",
    "topic": "special",
    "difficulty": 2,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Keep fluorescent lamps intact for designated collection.",
    "itemId": "bulb",
    "tag": "special",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "special"
    }
  },
  {
    "id": "visual-remote",
    "kind": "visual",
    "topic": "special",
    "difficulty": 3,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Use the electronics stream and handle any removable battery separately.",
    "itemId": "remote",
    "tag": "special",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "special"
    }
  },
  {
    "id": "visual-chemical",
    "kind": "visual",
    "topic": "special",
    "difficulty": 3,
    "prompt": "Which general waste stream does Tideglass use for this specimen?",
    "explanation": "Follow its label and local household hazardous waste collection instructions.",
    "itemId": "chemical",
    "tag": "special",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answer": "special"
    }
  },
  {
    "id": "material-banana",
    "kind": "material",
    "topic": "organics",
    "difficulty": 1,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Banana peel belongs to the organic group. Soft fruit peel with no plastic sticker or wrapper.",
    "itemId": "banana",
    "tag": "organic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "organic"
    }
  },
  {
    "id": "material-bottle",
    "kind": "material",
    "topic": "materials",
    "difficulty": 1,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Clean plastic beverage bottle belongs to the plastic group. Clear or tinted rigid drink bottle; empty liquids before sorting.",
    "itemId": "bottle",
    "tag": "plastic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "plastic"
    }
  },
  {
    "id": "material-apple",
    "kind": "material",
    "topic": "organics",
    "difficulty": 1,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Apple core belongs to the organic group. Look for the seed pocket and stem left after eating the fruit.",
    "itemId": "apple",
    "tag": "organic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "organic"
    }
  },
  {
    "id": "material-orange",
    "kind": "material",
    "topic": "organics",
    "difficulty": 1,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Orange peel belongs to the organic group. The thick, dimpled citrus skin is an organic fruit scrap.",
    "itemId": "orange",
    "tag": "organic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "organic"
    }
  },
  {
    "id": "material-vegetables",
    "kind": "material",
    "topic": "organics",
    "difficulty": 1,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Vegetable scraps belongs to the organic group. Look for leaves, stems, and peelings separated from packaging.",
    "itemId": "vegetables",
    "tag": "organic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "organic"
    }
  },
  {
    "id": "material-leaf",
    "kind": "material",
    "topic": "organics",
    "difficulty": 1,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Dry leaf belongs to the organic group. A dry, crisp leaf has visible veins and no plastic coating.",
    "itemId": "leaf",
    "tag": "organic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "organic"
    }
  },
  {
    "id": "material-grass",
    "kind": "material",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Grass clippings belongs to the organic group. The thin, cut blades identify untreated lawn trimmings.",
    "itemId": "grass",
    "tag": "organic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "organic"
    }
  },
  {
    "id": "material-eggshell",
    "kind": "material",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Eggshells belongs to the organic group. Hard, brittle shell fragments may have a thin membrane inside.",
    "itemId": "eggshell",
    "tag": "organic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "organic"
    }
  },
  {
    "id": "material-rind",
    "kind": "material",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Watermelon rind belongs to the organic group. The firm green shell and pale underside are parts of the fruit.",
    "itemId": "rind",
    "tag": "organic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "organic"
    }
  },
  {
    "id": "material-tea",
    "kind": "material",
    "topic": "organics",
    "difficulty": 3,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Loose used tea leaves belongs to the organic group. Look for loose wet leaves separated from the bag, staple, and tag.",
    "itemId": "tea",
    "tag": "organic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "organic"
    }
  },
  {
    "id": "material-branch",
    "kind": "material",
    "topic": "organics",
    "difficulty": 3,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Small plant cutting belongs to the organic group. A woody stem with cut ends or leaves is a plant trimming.",
    "itemId": "branch",
    "tag": "organic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "organic"
    }
  },
  {
    "id": "material-aluminum",
    "kind": "material",
    "topic": "materials",
    "difficulty": 1,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Clean aluminum can belongs to the metal group. A lightweight drink can usually has a pull tab and a thin metal wall.",
    "itemId": "aluminum",
    "tag": "metal",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "metal"
    }
  },
  {
    "id": "material-cardboard",
    "kind": "material",
    "topic": "materials",
    "difficulty": 1,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Clean cardboard box belongs to the paper group. Corrugated cardboard often shows a wavy middle layer along its edge.",
    "itemId": "cardboard",
    "tag": "paper",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "paper"
    }
  },
  {
    "id": "material-newspaper",
    "kind": "material",
    "topic": "materials",
    "difficulty": 1,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Clean newspaper belongs to the paper group. Look for dry printed newsprint without greasy stains.",
    "itemId": "newspaper",
    "tag": "paper",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "paper"
    }
  },
  {
    "id": "material-office-paper",
    "kind": "material",
    "topic": "materials",
    "difficulty": 1,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Clean office paper belongs to the paper group. Look for dry sheets without food stains or plastic lamination.",
    "itemId": "office-paper",
    "tag": "paper",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "paper"
    }
  },
  {
    "id": "material-glass-bottle",
    "kind": "material",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Clean glass beverage bottle belongs to the glass group. A rigid, heavy, transparent bottle and narrow neck are useful clues.",
    "itemId": "glass-bottle",
    "tag": "glass",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "glass"
    }
  },
  {
    "id": "material-jar",
    "kind": "material",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Clean glass jar belongs to the glass group. Look for thick glass, a wide mouth, and a removable lid.",
    "itemId": "jar",
    "tag": "glass",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "glass"
    }
  },
  {
    "id": "material-steel",
    "kind": "material",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Clean steel food can belongs to the metal group. A food can often has a rigid ribbed wall and a removable or pull-tab lid.",
    "itemId": "steel",
    "tag": "metal",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "metal"
    }
  },
  {
    "id": "material-rigid-tub",
    "kind": "material",
    "topic": "materials",
    "difficulty": 3,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Accepted clean rigid tub belongs to the plastic group. The tub holds its shape. Confirm that the material is accepted locally.",
    "itemId": "rigid-tub",
    "tag": "plastic",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "plastic"
    }
  },
  {
    "id": "material-paper-bag",
    "kind": "material",
    "topic": "materials",
    "difficulty": 3,
    "prompt": "Which material group best describes this specimen?",
    "explanation": "Clean kraft paper bag belongs to the paper group. Check that the bag is dry and has no wax or plastic lining.",
    "itemId": "paper-bag",
    "tag": "paper",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answer": "paper"
    }
  },
  {
    "id": "claim-source",
    "kind": "truth",
    "topic": "sorting",
    "difficulty": 2,
    "prompt": "Segregation starts where waste is generated.",
    "explanation": "Separating streams at home or school makes collection and recovery easier.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "true"
    }
  },
  {
    "id": "claim-symbols",
    "kind": "truth",
    "topic": "sorting",
    "difficulty": 2,
    "prompt": "A red bin has the same waste category in every collection system.",
    "explanation": "Read the written label. Bin colors vary between places and programs.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "false"
    }
  },
  {
    "id": "claim-tissue",
    "kind": "truth",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Used tissues can contaminate a batch of clean paper.",
    "explanation": "Keep used tissues separate from the clean paper stream.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "true"
    }
  },
  {
    "id": "claim-plastic",
    "kind": "truth",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "A recycling symbol alone guarantees that your local service accepts the item.",
    "explanation": "Acceptance varies with the material, shape, and collection program.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "false"
    }
  },
  {
    "id": "claim-glass",
    "kind": "truth",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "A glass drinking cup and a glass food jar are always accepted together.",
    "explanation": "Collection can distinguish container glass from cookware and drinking glasses.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "false"
    }
  },
  {
    "id": "claim-paper",
    "kind": "truth",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Keeping accepted paper dry helps preserve its value for recycling.",
    "explanation": "Moisture can damage the paper and contaminate the collection batch.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "true"
    }
  },
  {
    "id": "claim-metal",
    "kind": "truth",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "An empty accepted aluminum beverage can is a metal specimen.",
    "explanation": "The body of this packaging is aluminum, which is a metal.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "true"
    }
  },
  {
    "id": "claim-battery",
    "kind": "truth",
    "topic": "special",
    "difficulty": 2,
    "prompt": "A leaking battery belongs with clean metal cans.",
    "explanation": "Keep people away and ask a responsible adult or collection service for guidance.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "false"
    }
  },
  {
    "id": "claim-lamp",
    "kind": "truth",
    "topic": "special",
    "difficulty": 2,
    "prompt": "Broken fluorescent lamps should be reported to a responsible adult or designated service.",
    "explanation": "Keep clear of fragments and follow the applicable local handling guidance.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "true"
    }
  },
  {
    "id": "claim-electronics",
    "kind": "truth",
    "topic": "special",
    "difficulty": 2,
    "prompt": "An old phone belongs in the same recycling slot as a clean plastic bottle.",
    "explanation": "Phones have components and batteries that need an appropriate collection route.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "false"
    }
  },
  {
    "id": "claim-compost",
    "kind": "truth",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "A composting system needs the right feedstock and appropriate conditions.",
    "explanation": "Composting is a managed process. Check what your system accepts.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "true"
    }
  },
  {
    "id": "claim-mixed",
    "kind": "truth",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "An ordinary plastic bag becomes acceptable in a local compost bin if it holds leaves.",
    "explanation": "An ordinary plastic bag can contaminate the organics stream.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "false"
    }
  },
  {
    "id": "claim-leaves",
    "kind": "truth",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "Dry leaves can supply carbon-rich material in an appropriate compost system.",
    "explanation": "Accepted dry plant matter can complement wetter organics.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "true"
    }
  },
  {
    "id": "claim-sticker",
    "kind": "truth",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "A conventional plastic produce sticker belongs in the compost with the peel.",
    "explanation": "Remove ordinary plastic labels before adding accepted food scraps.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "false"
    }
  },
  {
    "id": "claim-prevention",
    "kind": "truth",
    "topic": "prevention",
    "difficulty": 2,
    "prompt": "Refilling a durable water bottle can avoid single-use packaging.",
    "explanation": "Reusing a suitable bottle can prevent waste before it is created.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "true"
    }
  },
  {
    "id": "claim-repair",
    "kind": "truth",
    "topic": "prevention",
    "difficulty": 2,
    "prompt": "Repairing a usable item can delay the need to discard it.",
    "explanation": "Safe repair and continued use can extend the useful life of a product.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "true"
    }
  },
  {
    "id": "claim-drains",
    "kind": "truth",
    "topic": "coast",
    "difficulty": 2,
    "prompt": "Litter in a street drain can travel to a waterway.",
    "explanation": "Runoff can move litter through drainage networks toward rivers and coasts.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "true"
    }
  },
  {
    "id": "claim-tide",
    "kind": "truth",
    "topic": "coast",
    "difficulty": 2,
    "prompt": "It is safe to enter rising water to collect litter during a school cleanup.",
    "explanation": "Stay above the waterline and notify the event leader when conditions change.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "false"
    }
  },
  {
    "id": "claim-mrf",
    "kind": "truth",
    "topic": "collection",
    "difficulty": 2,
    "prompt": "A materials recovery facility can support sorting and recovery of accepted waste streams.",
    "explanation": "A local facility can help prepare streams for composting or material recovery.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "true"
    }
  },
  {
    "id": "claim-burn",
    "kind": "truth",
    "topic": "collection",
    "difficulty": 2,
    "prompt": "Open burning is a suitable way to manage mixed household solid waste.",
    "explanation": "Open burning of solid waste is prohibited under RA 9003. Use the appropriate local service.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "true",
          "label": "True"
        },
        {
          "id": "false",
          "label": "False"
        }
      ],
      "answer": "false"
    }
  },
  {
    "id": "case-canteen-paper",
    "kind": "scenario",
    "topic": "sorting",
    "difficulty": 2,
    "prompt": "The school collection accepts clean paper. A lunch tray holds a dry flyer and a greasy wrapper. How should the team sort them?",
    "explanation": "Separating the clean flyer keeps food grease out of the paper stream.",
    "image": "assets/expedition/games/stages/quiz-foundations.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Keep the clean flyer with paper and follow the residual route for the wrapper."
        },
        {
          "id": "action-1",
          "label": "Place the flyer and greasy wrapper together in paper."
        },
        {
          "id": "action-2",
          "label": "Put both in the organics bin."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-unknown-label",
    "kind": "scenario",
    "topic": "sorting",
    "difficulty": 2,
    "prompt": "A volunteer sees an unmarked container beside labeled sorting bins. What should they do before putting waste inside?",
    "explanation": "A written label or staff confirmation is a better guide than color.",
    "image": "assets/expedition/games/stages/quiz-foundations.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Ask the station lead which stream the container serves."
        },
        {
          "id": "action-1",
          "label": "Decide from the container color."
        },
        {
          "id": "action-2",
          "label": "Assume it takes all recyclables."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-recycling-tub",
    "kind": "scenario",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "A family has an empty rigid plastic tub. Which detail matters when choosing its route?",
    "explanation": "Material and local acceptance determine whether to use the collection stream.",
    "image": "assets/expedition/games/stages/quiz-materials.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Whether the local program accepts that type of rigid plastic."
        },
        {
          "id": "action-1",
          "label": "Whether the tub feels light."
        },
        {
          "id": "action-2",
          "label": "Whether the lid has the same color."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-office-paper",
    "kind": "scenario",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "A stack of clean office paper arrived beside a leaking drink. Which action protects the usable paper?",
    "explanation": "Keeping dry paper separate protects the clean stream.",
    "image": "assets/expedition/games/stages/quiz-materials.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Move the still-dry sheets away from the spill."
        },
        {
          "id": "action-1",
          "label": "Put the dry sheets on top of the wet pile."
        },
        {
          "id": "action-2",
          "label": "Store both under the dripping container."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-jar-lid",
    "kind": "scenario",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "The collection instructions accept empty glass jars and ask residents to separate lids. How should this jar be prepared?",
    "explanation": "Use the posted instructions for each component.",
    "image": "assets/expedition/games/stages/quiz-materials.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Follow the label’s separate instructions for the jar and lid."
        },
        {
          "id": "action-1",
          "label": "Leave the lid attached because both fit in the bin."
        },
        {
          "id": "action-2",
          "label": "Put the jar into the metal stream with its lid."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-empty-metal",
    "kind": "scenario",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "The facility accepts clean empty beverage cans. A can still contains soda. What fits that collection rule?",
    "explanation": "Removing contents helps keep the accepted stream clean.",
    "image": "assets/expedition/games/stages/quiz-materials.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Empty and prepare the can according to the facility instructions."
        },
        {
          "id": "action-1",
          "label": "Send the can with the soda still inside."
        },
        {
          "id": "action-2",
          "label": "Place it with the dry paper."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-compost-pilot",
    "kind": "scenario",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "A school compost pilot lists fruit and vegetable scraps as accepted. Where should its plain apple core go?",
    "explanation": "The apple core is within the school’s stated organics program.",
    "image": "assets/expedition/games/stages/quiz-mastery.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Use the labeled collection for accepted fruit scraps."
        },
        {
          "id": "action-1",
          "label": "Put it with clean paper."
        },
        {
          "id": "action-2",
          "label": "Leave it on the pavement for someone else."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-compost-liner",
    "kind": "scenario",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "A conventional plastic liner holds accepted vegetable scraps. What should happen at this school’s drop-off?",
    "explanation": "The liner can contaminate the organics stream.",
    "image": "assets/expedition/games/stages/quiz-mastery.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Separate the liner from the scraps using the school’s posted procedure."
        },
        {
          "id": "action-1",
          "label": "Place liner and scraps together in compost."
        },
        {
          "id": "action-2",
          "label": "Place the whole bundle in paper."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-grease-bin",
    "kind": "scenario",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "A local compost station lists plant trimmings only. A student has cooking oil to discard. What should the student do?",
    "explanation": "Liquid oil needs its own guidance and can harm waterways.",
    "image": "assets/expedition/games/stages/quiz-mastery.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Ask a responsible adult for the designated local oil route."
        },
        {
          "id": "action-1",
          "label": "Pour it onto the compost pile."
        },
        {
          "id": "action-2",
          "label": "Pour it into a storm drain."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-used-battery",
    "kind": "scenario",
    "topic": "special",
    "difficulty": 2,
    "prompt": "A student notices a damaged battery on the school grounds. What is the safest response?",
    "explanation": "Damaged batteries should be handled only through the proper supervised procedure.",
    "image": "assets/expedition/games/stages/quiz-materials.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Keep clear and report the location to a teacher."
        },
        {
          "id": "action-1",
          "label": "Put it in the metal bin."
        },
        {
          "id": "action-2",
          "label": "Carry it to the classroom to identify it."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-old-phone",
    "kind": "scenario",
    "topic": "special",
    "difficulty": 2,
    "prompt": "A family is retiring a phone that cannot be repaired. Which route best fits the item?",
    "explanation": "Electronics need a collection channel suitable for their components.",
    "image": "assets/expedition/games/stages/quiz-materials.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Ask about a designated electronics take-back or collection program."
        },
        {
          "id": "action-1",
          "label": "Put it in the plastic bin."
        },
        {
          "id": "action-2",
          "label": "Break it up before mixed collection."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-syringe",
    "kind": "scenario",
    "topic": "special",
    "difficulty": 2,
    "prompt": "A community volunteer finds a discarded syringe among harmless litter. What should the volunteer do?",
    "explanation": "Let trained personnel handle sharps through the designated procedure.",
    "image": "assets/expedition/games/stages/quiz-materials.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Keep clear, warn others nearby, and report it to the event lead."
        },
        {
          "id": "action-1",
          "label": "Pick it up and put it into the glass bin."
        },
        {
          "id": "action-2",
          "label": "Ask a child to move it to the collection pile."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-chemical",
    "kind": "scenario",
    "topic": "special",
    "difficulty": 2,
    "prompt": "An unlabeled container is leaking beside the collection point. How should a student respond?",
    "explanation": "Unknown leaking substances should be reported without direct handling.",
    "image": "assets/expedition/games/stages/quiz-materials.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Keep away and notify the responsible adult or local service."
        },
        {
          "id": "action-1",
          "label": "Open it to find out what it contains."
        },
        {
          "id": "action-2",
          "label": "Pour the contents into another bin."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-refill",
    "kind": "scenario",
    "topic": "prevention",
    "difficulty": 2,
    "prompt": "A school is choosing between repeated single-use cups and a maintained refill station. Which plan prevents more cup waste?",
    "explanation": "Refilling prevents packaging waste at the source.",
    "image": "assets/expedition/games/stages/quiz-foundations.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Provide refills and encourage suitable reusable bottles."
        },
        {
          "id": "action-1",
          "label": "Buy disposable cups in larger boxes."
        },
        {
          "id": "action-2",
          "label": "Change the color of disposable cups."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-portion",
    "kind": "scenario",
    "topic": "prevention",
    "difficulty": 2,
    "prompt": "A canteen notices that many students leave rice uneaten. Which action directly reduces that waste?",
    "explanation": "Flexible portions reduce surplus food before it becomes waste.",
    "image": "assets/expedition/games/stages/quiz-foundations.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Offer smaller starting portions with the option for more."
        },
        {
          "id": "action-1",
          "label": "Buy another bin for the same portions."
        },
        {
          "id": "action-2",
          "label": "Only change the label on the bin."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-notebook",
    "kind": "scenario",
    "topic": "prevention",
    "difficulty": 2,
    "prompt": "A notebook has many unused pages and can still be used safely. What should a student do first?",
    "explanation": "Using remaining pages extends the useful life of the notebook.",
    "image": "assets/expedition/games/stages/quiz-foundations.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Use the remaining pages for drafts or notes."
        },
        {
          "id": "action-1",
          "label": "Discard it so a new notebook can take its place."
        },
        {
          "id": "action-2",
          "label": "Wet the pages before storing it."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-school-audit",
    "kind": "scenario",
    "topic": "prevention",
    "difficulty": 2,
    "prompt": "Students want to measure whether a reusable lunch-container program is working. What should they compare?",
    "explanation": "Comparable counts connect the change to the waste-prevention goal.",
    "image": "assets/expedition/games/stages/quiz-foundations.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Counts of single-use containers over comparable periods."
        },
        {
          "id": "action-1",
          "label": "The color of the classroom bins."
        },
        {
          "id": "action-2",
          "label": "The number of posters on one day."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-clean-up-tide",
    "kind": "scenario",
    "topic": "coast",
    "difficulty": 2,
    "prompt": "During a beach cleanup, the tide begins covering the working area. What should the group do?",
    "explanation": "Pause the work and prioritize the group’s safety.",
    "image": "assets/expedition/games/stages/quiz-fieldwork.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Move to a safe dry area and follow the event lead."
        },
        {
          "id": "action-1",
          "label": "Stay in the rising water to finish the row."
        },
        {
          "id": "action-2",
          "label": "Send one volunteer alone past the boundary."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-storm-drain",
    "kind": "scenario",
    "topic": "coast",
    "difficulty": 2,
    "prompt": "Litter is visible inside a deep storm drain. What is the appropriate response?",
    "explanation": "Trained personnel can address the obstruction safely.",
    "image": "assets/expedition/games/stages/quiz-fieldwork.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Report its location to the responsible service."
        },
        {
          "id": "action-1",
          "label": "Climb down to pull it out."
        },
        {
          "id": "action-2",
          "label": "Push it farther into the drain."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-wind",
    "kind": "scenario",
    "topic": "coast",
    "difficulty": 2,
    "prompt": "Light wrappers keep blowing from a cleanup staging point toward the shore. Which adjustment helps?",
    "explanation": "Containing lightweight litter keeps it from escaping during collection.",
    "image": "assets/expedition/games/stages/quiz-fieldwork.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Secure filled bags and keep them inside the approved staging area."
        },
        {
          "id": "action-1",
          "label": "Leave bags open beside the water."
        },
        {
          "id": "action-2",
          "label": "Move loose wrappers closer to the tide to collect them later."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-segregated-day",
    "kind": "scenario",
    "topic": "collection",
    "difficulty": 2,
    "prompt": "Your barangay collects separate streams on different days. When should you set out a bag of clean accepted recyclables?",
    "explanation": "Use the local schedule and keep streams separate.",
    "image": "assets/expedition/games/stages/quiz-fieldwork.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Follow the posted schedule for that stream."
        },
        {
          "id": "action-1",
          "label": "Use whichever collection time is earliest."
        },
        {
          "id": "action-2",
          "label": "Combine it with food scraps to avoid a second trip."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-drop-off",
    "kind": "scenario",
    "topic": "collection",
    "difficulty": 2,
    "prompt": "A resident learns that a proposal for paper recovery depends on a local facility. What should the team verify before launch?",
    "explanation": "Knowing the receiving stream prevents an unsuitable collection plan.",
    "image": "assets/expedition/games/stages/quiz-fieldwork.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Which paper the facility accepts and how the handoff works."
        },
        {
          "id": "action-1",
          "label": "Only the color of the collection bins."
        },
        {
          "id": "action-2",
          "label": "That all paper products look similar."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-shared-booth",
    "kind": "scenario",
    "topic": "collection",
    "difficulty": 2,
    "prompt": "Two volunteers receive mixed bags at a safe, supervised station. What helps the public segregate items before handing them over?",
    "explanation": "A clear sorting station supports segregation at the point of disposal.",
    "image": "assets/expedition/games/stages/quiz-fieldwork.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Place clear labels and examples at the intake point."
        },
        {
          "id": "action-1",
          "label": "Hide the labels to avoid crowding the table."
        },
        {
          "id": "action-2",
          "label": "Use the same unmarked container for every stream."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "case-overflow",
    "kind": "scenario",
    "topic": "collection",
    "difficulty": 2,
    "prompt": "An official collection container has overflowed beside a walkway. What should a student do?",
    "explanation": "A responsible adult can manage the overflow and prevent litter from escaping.",
    "image": "assets/expedition/games/stages/quiz-fieldwork.jpg",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "action-0",
          "label": "Notify the staff and use a designated alternative."
        },
        {
          "id": "action-1",
          "label": "Pile another bag beside the overflow."
        },
        {
          "id": "action-2",
          "label": "Move the waste into a drain."
        }
      ],
      "answer": "action-0"
    }
  },
  {
    "id": "match-starter",
    "kind": "matching",
    "topic": "sorting",
    "difficulty": 2,
    "prompt": "Assign three everyday specimens to their Tideglass streams.",
    "explanation": "Match the whole item to its Tideglass stream, taking its condition and handling needs into account.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answers": {
        "banana": "biodegradable",
        "bottle": "recyclable",
        "tissue": "residual"
      },
      "materials": false
    }
  },
  {
    "id": "match-school-bench",
    "kind": "matching",
    "topic": "special",
    "difficulty": 2,
    "prompt": "Sort the school collection samples. A retired electronic device needs its own stream.",
    "explanation": "Match the whole item to its Tideglass stream, taking its condition and handling needs into account.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answers": {
        "newspaper": "recyclable",
        "mask": "residual",
        "remote": "special"
      },
      "materials": false
    }
  },
  {
    "id": "match-kitchen",
    "kind": "matching",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "Sort the kitchen samples by whole-item condition.",
    "explanation": "Match the whole item to its Tideglass stream, taking its condition and handling needs into account.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answers": {
        "rind": "biodegradable",
        "dirty-pouch": "residual",
        "steel": "recyclable"
      },
      "materials": false
    }
  },
  {
    "id": "match-coast",
    "kind": "matching",
    "topic": "coast",
    "difficulty": 2,
    "prompt": "Assign the catalog samples from a supervised coastal audit to a stream.",
    "explanation": "Match the whole item to its Tideglass stream, taking its condition and handling needs into account.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answers": {
        "wrapper": "residual",
        "glass-bottle": "recyclable",
        "battery": "special"
      },
      "materials": false
    }
  },
  {
    "id": "match-paper-test",
    "kind": "matching",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Match the clean fiber and the foil-lined packaging to the appropriate general stream.",
    "explanation": "Match the whole item to its Tideglass stream, taking its condition and handling needs into account.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answers": {
        "office-paper": "recyclable",
        "foil-pouch": "residual",
        "paper-bag": "recyclable"
      },
      "materials": false
    }
  },
  {
    "id": "match-garden",
    "kind": "matching",
    "topic": "organics",
    "difficulty": 2,
    "prompt": "Match both plant specimens and the contaminated tray to their streams.",
    "explanation": "Match the whole item to its Tideglass stream, taking its condition and handling needs into account.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answers": {
        "branch": "biodegradable",
        "grass": "biodegradable",
        "foam": "residual"
      },
      "materials": false
    }
  },
  {
    "id": "match-mixed-household",
    "kind": "matching",
    "topic": "sorting",
    "difficulty": 2,
    "prompt": "Compare two used hygiene items with the accepted rigid container.",
    "explanation": "Match the whole item to its Tideglass stream, taking its condition and handling needs into account.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "biodegradable",
          "label": "Biodegradable"
        },
        {
          "id": "recyclable",
          "label": "Recyclable"
        },
        {
          "id": "residual",
          "label": "Residual"
        },
        {
          "id": "special",
          "label": "Special Waste"
        }
      ],
      "answers": {
        "diaper": "residual",
        "pad": "residual",
        "rigid-tub": "recyclable"
      },
      "materials": false
    }
  },
  {
    "id": "match-rigid",
    "kind": "matching",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Match three rigid specimens to their main materials.",
    "explanation": "Match the specimen to its main material. Collection still depends on the condition of the item and local acceptance.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answers": {
        "glass-bottle": "glass",
        "bottle": "plastic",
        "aluminum": "metal"
      },
      "materials": true
    }
  },
  {
    "id": "match-fiber-bench",
    "kind": "matching",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Match the two fiber specimens and a plant specimen to their materials.",
    "explanation": "Match the specimen to its main material. Collection still depends on the condition of the item and local acceptance.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answers": {
        "paper-bag": "paper",
        "cardboard": "paper",
        "tea": "organic"
      },
      "materials": true
    }
  },
  {
    "id": "match-container-bench",
    "kind": "matching",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Match the lidded jar, steel can, and rigid tub to their main materials.",
    "explanation": "Match the specimen to its main material. Collection still depends on the condition of the item and local acceptance.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answers": {
        "jar": "glass",
        "steel": "metal",
        "rigid-tub": "plastic"
      },
      "materials": true
    }
  },
  {
    "id": "match-school-materials",
    "kind": "matching",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Match the school’s fruit, newspaper and drink container to their materials.",
    "explanation": "Match the specimen to its main material. Collection still depends on the condition of the item and local acceptance.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answers": {
        "apple": "organic",
        "newspaper": "paper",
        "bottle": "plastic"
      },
      "materials": true
    }
  },
  {
    "id": "match-full-audit",
    "kind": "matching",
    "topic": "materials",
    "difficulty": 2,
    "prompt": "Match one specimen from every material on the research bench.",
    "explanation": "Match the specimen to its main material. Collection still depends on the condition of the item and local acceptance.",
    "status": "Published",
    "version": 1,
    "task": {
      "options": [
        {
          "id": "paper",
          "label": "Paper"
        },
        {
          "id": "organic",
          "label": "Organic"
        },
        {
          "id": "plastic",
          "label": "Plastic"
        },
        {
          "id": "glass",
          "label": "Glass"
        },
        {
          "id": "metal",
          "label": "Metal"
        }
      ],
      "answers": {
        "office-paper": "paper",
        "orange": "organic",
        "rigid-tub": "plastic",
        "jar": "glass",
        "aluminum": "metal"
      },
      "materials": true
    }
  },
  {
    "id": "order-record-audit",
    "kind": "sequence",
    "topic": "prevention",
    "difficulty": 3,
    "prompt": "Order a school audit that needs counts before it can compare streams.",
    "explanation": "The plan defines what to count. Comparison and action depend on the collected evidence.",
    "status": "Published",
    "version": 1,
    "task": {
      "steps": [
        {
          "id": "step-0",
          "label": "Choose a measurement period and category labels."
        },
        {
          "id": "step-1",
          "label": "Count items during the chosen period."
        },
        {
          "id": "step-2",
          "label": "Compare counts across the labeled categories."
        },
        {
          "id": "step-3",
          "label": "Select one prevention action from the findings."
        }
      ],
      "acceptedOrders": [
        [
          "step-0",
          "step-1",
          "step-2",
          "step-3"
        ]
      ]
    }
  },
  {
    "id": "order-pilot-review",
    "kind": "sequence",
    "topic": "prevention",
    "difficulty": 3,
    "prompt": "The lab wants to check a refill pilot against a baseline. Order the evidence steps.",
    "explanation": "A baseline must precede the intervention. The comparison requires both measurements.",
    "status": "Published",
    "version": 1,
    "task": {
      "steps": [
        {
          "id": "step-0",
          "label": "Record cup use before the pilot."
        },
        {
          "id": "step-1",
          "label": "Introduce the refill pilot."
        },
        {
          "id": "step-2",
          "label": "Measure cup use during a comparable week."
        },
        {
          "id": "step-3",
          "label": "Compare the two measurements."
        }
      ],
      "acceptedOrders": [
        [
          "step-0",
          "step-1",
          "step-2",
          "step-3"
        ]
      ]
    }
  },
  {
    "id": "order-labeled-jar",
    "kind": "sequence",
    "topic": "materials",
    "difficulty": 3,
    "prompt": "Order the lab’s check for an accepted jar. The station requires approval before the drop.",
    "explanation": "The stated workflow requires the jar to be prepared and checked before collection.",
    "status": "Published",
    "version": 1,
    "task": {
      "steps": [
        {
          "id": "step-0",
          "label": "Read the local jar and lid instructions."
        },
        {
          "id": "step-1",
          "label": "Prepare the jar according to those instructions."
        },
        {
          "id": "step-2",
          "label": "Ask the station lead to approve the prepared jar."
        },
        {
          "id": "step-3",
          "label": "Place the approved jar in the marked collection."
        }
      ],
      "acceptedOrders": [
        [
          "step-0",
          "step-1",
          "step-2",
          "step-3"
        ]
      ]
    }
  },
  {
    "id": "order-batch-card",
    "kind": "sequence",
    "topic": "collection",
    "difficulty": 3,
    "prompt": "Order the station’s batch handoff. The receiving crew needs the final count on the label.",
    "explanation": "Segregation precedes counting. The final count is required on the label before handoff.",
    "status": "Published",
    "version": 1,
    "task": {
      "steps": [
        {
          "id": "step-0",
          "label": "Separate the approved items into streams."
        },
        {
          "id": "step-1",
          "label": "Count the items in the chosen stream."
        },
        {
          "id": "step-2",
          "label": "Write that count on the handoff label."
        },
        {
          "id": "step-3",
          "label": "Hand the labeled batch to the crew."
        }
      ],
      "acceptedOrders": [
        [
          "step-0",
          "step-1",
          "step-2",
          "step-3"
        ]
      ]
    }
  },
  {
    "id": "order-compost-check",
    "kind": "sequence",
    "topic": "organics",
    "difficulty": 3,
    "prompt": "Order the acceptance check at a supervised organics program.",
    "explanation": "Identify accepted inputs and remove unsuitable packaging before using the organics stream.",
    "status": "Published",
    "version": 1,
    "task": {
      "steps": [
        {
          "id": "step-0",
          "label": "Read the program’s accepted-feedstock list."
        },
        {
          "id": "step-1",
          "label": "Check the offered scraps against the list."
        },
        {
          "id": "step-2",
          "label": "Separate accepted scraps from ordinary packaging."
        },
        {
          "id": "step-3",
          "label": "Add the accepted scraps to the marked station."
        }
      ],
      "acceptedOrders": [
        [
          "step-0",
          "step-1",
          "step-2",
          "step-3"
        ]
      ]
    }
  },
  {
    "id": "order-safe-boundary",
    "kind": "sequence",
    "topic": "coast",
    "difficulty": 3,
    "prompt": "Order a supervised cleanup in which helpers enter only after the briefing.",
    "explanation": "The leader must define and communicate the safe area before collection begins.",
    "status": "Published",
    "version": 1,
    "task": {
      "steps": [
        {
          "id": "step-0",
          "label": "Have the leader determine a safe dry boundary."
        },
        {
          "id": "step-1",
          "label": "Brief helpers on the marked boundary and reporting procedure."
        },
        {
          "id": "step-2",
          "label": "Collect ordinary litter inside the approved area."
        },
        {
          "id": "step-3",
          "label": "Hand off the sorted bags at the staging point."
        }
      ],
      "acceptedOrders": [
        [
          "step-0",
          "step-1",
          "step-2",
          "step-3"
        ]
      ]
    }
  },
  {
    "id": "order-report-hazard",
    "kind": "sequence",
    "topic": "special",
    "difficulty": 3,
    "prompt": "Order the site’s response to a suspected leaking container. The group stays clear while the lead contacts the designated service.",
    "explanation": "Keeping clear is the immediate action. Reporting and resumption follow the leader’s procedure.",
    "status": "Published",
    "version": 1,
    "task": {
      "steps": [
        {
          "id": "step-0",
          "label": "Stop work in the immediate area and keep people clear."
        },
        {
          "id": "step-1",
          "label": "Tell the event lead where the container was seen."
        },
        {
          "id": "step-2",
          "label": "The lead reports the location to the designated service."
        },
        {
          "id": "step-3",
          "label": "Wait for the lead’s instructions before resuming nearby work."
        }
      ],
      "acceptedOrders": [
        [
          "step-0",
          "step-1",
          "step-2",
          "step-3"
        ]
      ]
    }
  },
  {
    "id": "order-weigh-station",
    "kind": "sequence",
    "topic": "collection",
    "difficulty": 3,
    "prompt": "Order a weigh station workflow that calculates net waste weight.",
    "explanation": "Subtracting the empty container weight gives the weight of the collected material alone.",
    "status": "Published",
    "version": 1,
    "task": {
      "steps": [
        {
          "id": "step-0",
          "label": "Record the empty container weight."
        },
        {
          "id": "step-1",
          "label": "Place the sorted waste in the container."
        },
        {
          "id": "step-2",
          "label": "Record the filled container weight."
        },
        {
          "id": "step-3",
          "label": "Subtract the empty weight from the filled weight."
        }
      ],
      "acceptedOrders": [
        [
          "step-0",
          "step-1",
          "step-2",
          "step-3"
        ]
      ]
    }
  },
  {
    "id": "order-proof-label",
    "kind": "sequence",
    "topic": "sorting",
    "difficulty": 3,
    "prompt": "Order a label test in which revised labels are based on observed mistakes.",
    "explanation": "The revisions rely on the trial results rather than assumptions about what people understand.",
    "status": "Published",
    "version": 1,
    "task": {
      "steps": [
        {
          "id": "step-0",
          "label": "Draft labels and examples for each stream."
        },
        {
          "id": "step-1",
          "label": "Ask a trial group to use the station."
        },
        {
          "id": "step-2",
          "label": "Record where the trial group gets confused."
        },
        {
          "id": "step-3",
          "label": "Revise the labels from those observations."
        }
      ],
      "acceptedOrders": [
        [
          "step-0",
          "step-1",
          "step-2",
          "step-3"
        ]
      ]
    }
  },
  {
    "id": "order-safe-reuse",
    "kind": "sequence",
    "topic": "prevention",
    "difficulty": 3,
    "prompt": "Order the school’s reuse check. The teacher must approve the cleaned container before it goes into shared use.",
    "explanation": "The procedure checks suitability and cleanliness before shared use.",
    "status": "Published",
    "version": 1,
    "task": {
      "steps": [
        {
          "id": "step-0",
          "label": "Ask whether the container is suitable for the intended reuse."
        },
        {
          "id": "step-1",
          "label": "Clean the suitable container using the school procedure."
        },
        {
          "id": "step-2",
          "label": "Have the teacher approve the cleaned container."
        },
        {
          "id": "step-3",
          "label": "Place the approved container in the shared supply."
        }
      ],
      "acceptedOrders": [
        [
          "step-0",
          "step-1",
          "step-2",
          "step-3"
        ]
      ]
    }
  }
]$ecosort_quiz_seed$::jsonb) entry
on conflict (id) do nothing;
