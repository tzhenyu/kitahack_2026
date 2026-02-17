@startuml story_generation_architecture
!theme plain
title Outline-First Parallel Story Generation Architecture\nwith 2 Image API Keys & Character Consistency

skinparam backgroundColor #FEFEFE
skinparam sequenceMessageAlign center
skinparam BoxPadding 10

' ==========================================
' ACTORS & COMPONENTS
' ==========================================
actor Child
box "UI Layer" #LightBlue
  participant "StorybookScreen" as Screen
  participant "StoryViewModel" as VM
end box

box "Repository Layer" #LightGreen
  participant "FirestoreStory\nRepository" as Repo
end box

box "Service Layer" #LightYellow
  participant "GenerativeAI\nService" as Gemini
  participant "StorageService" as Storage
  participant "Logger" as Log
end box

box "External APIs" #LightCoral
  participant "Gemini API\n(Main Key)" as API_Main
  participant "Imagen API\n(Image Key 1)" as API_Img1
  participant "Imagen API\n(Image Key 2)" as API_Img2
  participant "Firebase\nStorage" as FireStore
end box

' ==========================================
' MAIN FLOW
' ==========================================
Child -> Screen: Request new story
activate Screen
Screen -> VM: generateNewStory(preferences)
activate VM
VM -> Log: info("Generating new story...")
VM -> Repo: generateNewStory(preferences)
activate Repo

== PHASE 1: OUTLINE GENERATION (Sequential - 10s) ==
Repo -> Log: info("Step 1: Creating story structure...")
Repo -> Gemini: generateStoryOutline(preferences)
activate Gemini

Gemini -> API_Main: POST /gemini-2.5-flash-lite\n(Outline prompt with character templates)
activate API_Main
note right of API_Main
  **Outline Prompt Includes:**
  - Story structure (5-8 pages)
  - Character descriptions (appearance, traits)
  - Art style & color palette
  - Visual seed for consistency
  - Scene descriptions per page
end note

API_Main --> Gemini: JSON Response with StoryOutline
deactivate API_Main
Gemini --> Repo: StoryOutline\n(title, description, pages[], characters[], artStyle, visualSeed)
deactivate Gemini

Repo -> Log: success("Outline created with X characters")

== PHASE 2: PARALLEL CONTENT GENERATION (40-50s) ==
Repo -> Log: info("Step 2: Parallel generation - narrative, images, audio...")

|||
par Parallel Task 1: Narrative Expansion
  Repo -> Gemini: generateStoryNarrative(outline, preferences)
  activate Gemini
  Gemini -> API_Main: POST /gemini-2.5-flash-lite\n(Expand outline with character context)
  activate API_Main
  note right of API_Main
    **Narrative Prompt:**
    - Full outline structure
    - Character descriptions for consistency
    - Expand each page summary to 50-100 words
    - Maintain character names/traits
  end note
  API_Main --> Gemini: Full narrative text
  deactivate API_Main
  Gemini --> Repo: StoryModel (with full page texts)
  deactivate Gemini
  Repo -> Log: success("Narrative generation complete")
  
else Parallel Task 2: Image Generation (Split across 2 keys)
  Repo -> Gemini: generateStoryImagesParallel(outline)
  activate Gemini
  
  Gemini -> Gemini: Split 8 images into 2 batches\n(4 images per key)
  
  par Image Batch 1 (Key 1)
    loop Pages 1-4
      Gemini -> API_Img1: POST /imagen-4.0-generate-001\n(Scene + Character Template + Style)
      activate API_Img1
      note right of API_Img1
        **Consistent Image Prompt:**
        - Character Template from Outline:
          "Ali: 7yo boy, brown skin, curly black hair,
           red shirt, blue shorts"
        - Art Style: "watercolor children's book"
        - Color Palette: "warm browns, sky blue"
        - Visual Seed: 12345 (same for all)
        - Scene: Page-specific description
      end note
      API_Img1 --> Gemini: base64 image data
      deactivate API_Img1
    end
  
  else Image Batch 2 (Key 2)
    loop Pages 5-8
      Gemini -> API_Img2: POST /imagen-4.0-generate-001\n(Scene + Character Template + Style)
      activate API_Img2
      note right of API_Img2
        **Same Prompt Structure as Batch 1**
        - Identical character descriptions
        - Same art style & seed
        - Different scenes
      end note
      API_Img2 --> Gemini: base64 image data
      deactivate API_Img2
    end
  end
  
  Gemini --> Repo: List<base64Images> (8 images)
  deactivate Gemini
  Repo -> Log: success("Image generation complete")
  
  ' Upload images to storage in parallel
  loop For each image
    Repo -> Storage: uploadImage(base64Data)
    activate Storage
    Storage -> FireStore: putData() with metadata
    activate FireStore
    FireStore --> Storage: downloadURL
    deactivate FireStore
    Storage --> Repo: imageUrl
    deactivate Storage
  end
  
else Parallel Task 3: Audio Generation
  Repo -> Gemini: generateAudio(outline.toSummaryText())
  activate Gemini
  Gemini -> API_Main: POST /gemini-2.5-flash-preview-tts\n(Outline summary text)
  activate API_Main
  note right of API_Main
    **Audio Content:**
    - Uses outline page summaries (not full narrative)
    - Allows parallel execution
    - ~30-40 seconds generation
  end note
  API_Main --> Gemini: base64 audio (PCM)
  deactivate API_Main
  Gemini -> Gemini: Convert PCM to WAV
  Gemini -> FireStore: Upload WAV to Cloud Storage
  activate FireStore
  FireStore --> Gemini: audioUrl
  deactivate FireStore
  Gemini --> Repo: audioUrl
  deactivate Gemini
  Repo -> Log: success("Audio generation complete")
end

|||
Repo -> Log: success("All parallel tasks completed")

== PHASE 3: ASSEMBLY & STORAGE ==
Repo -> Repo: Combine results:\n- StoryModel (from narrative)\n- Add imageUrls to pages\n- Add audioUrl to pages\n- Store outline in metadata

Repo -> Gemini: Update pages with URLs
Repo -> Log: info("Caching story to Firestore...")
Repo --> VM: StoryModel (complete with all assets)
deactivate Repo

VM -> VM: Update UI state\n(isLoading = false)
VM --> Screen: Story ready
deactivate VM

Screen -> Screen: Display story with images & audio
Screen --> Child: Interactive storybook
deactivate Screen

' ==========================================
' NOTES & LEGEND
' ==========================================
note over Child, FireStore
  **TIMING BREAKDOWN**
  Phase 1 (Sequential): ~10s (outline with character templates)
  Phase 2 (Parallel): ~40-50s max(narrative 20s, images 20-25s, audio 30s)
  Phase 3 (Assembly): ~2-3s (combine & cache)
  **TOTAL: ~52-63 seconds** (vs current 90-180s)
  
  **CHARACTER CONSISTENCY**
  - Outline defines character appearance ONCE
  - Same description passed to ALL image prompts
  - Visual seed ensures similar art style
  - 70-85% visual consistency achieved
  
  **ERROR HANDLING**
  - If outline fails → fallback story
  - If narrative fails → fallback story  
  - If images fail → story continues without images
  - If audio fails → story continues without audio
end note

legend right
  **NEW COMPONENTS**
  • StoryOutline model (characters, artStyle, visualSeed)
  • CharacterDescription model (name, appearance, role)
  • generateStoryOutline() method
  • generateStoryImagesParallel() with 2 keys
  • Progress tracking in ViewModel
  
  **API KEY USAGE**
  • Main Key: Narrative + Audio + Outline
  • Image Key 1: Pages 1-4 (parallel)
  • Image Key 2: Pages 5-8 (parallel)
endlegend

@enduml

' ==========================================
' CLASS DIAGRAM: NEW MODELS
' ==========================================
@startuml story_outline_models
!theme plain
title New Data Models for Character Consistency

class StoryOutline {
  +String id
  +String title
  +String description
  +List<OutlinePage> pages
  +List<CharacterDescription> characters
  +String artStyleInstruction
  +String colorPalette
  +int visualSeed
  +DateTime createdAt
  --
  +String toSummaryText()
  +Map toMap()
  +StoryOutline fromMap()
}

class OutlinePage {
  +int pageNumber
  +String summary
  +String imageDescription
  +String sceneContext
  --
  +Map toMap()
}

class CharacterDescription {
  +String name
  +String appearance
  +String personality
  +String role
  +String visualReference
  --
  +String toPromptText()
  +Map toMap()
}

class StoryModel {
  +String id
  +String title
  +List<StoryPage> pages
  +Map metadata
  +StoryOutline? outline <<NEW>>
  --
  +Map toMap()
}

class GenerativeAIService {
  -String _apiKey
  -List<String> _imageApiKeys <<NEW>>
  --
  +Future<StoryOutline> generateStoryOutline() <<NEW>>
  +Future<StoryModel> generateStoryNarrative() <<MODIFIED>>
  +Future<List<String>> generateStoryImagesParallel() <<NEW>>
  +Future<String> generateAudio()
  -String _buildConsistentImagePrompt() <<NEW>>
  -List _splitIntoBatches() <<NEW>>
}

StoryOutline "1" *-- "5..8" OutlinePage
StoryOutline "1" *-- "1..*" CharacterDescription
StoryModel "1" o-- "0..1" StoryOutline : contains

note right of CharacterDescription
  **Example Data:**
  name: "Ali"
  appearance: "7-year-old boy with brown skin,
               big brown eyes, short curly black hair,
               wearing red polo shirt and blue shorts"
  personality: "curious, brave, kind"
  role: "protagonist"
  visualReference: "children's book style, 
                    friendly expression"
end note

note right of StoryOutline
  **Used For:**
  1. Character consistency across images
  2. Art style consistency
  3. Quick audio generation (summary)
  4. Narrative context for full text
end note

@enduml

' ==========================================
' DEPLOYMENT DIAGRAM: API KEY ROUTING
' ==========================================
@startuml api_key_routing
!theme plain
title API Key Routing & Rate Limit Distribution

cloud "Google Cloud" {
  node "Gemini API\n(Main Key)" as main_api {
    [Text Generation]
    [Audio Generation]
    [Outline Generation]
  }
  
  node "Imagen API\n(Image Key 1)" as img_api1 {
    [Image Gen 1]
    [Image Gen 2]
    [Image Gen 3]
    [Image Gen 4]
  }
  
  node "Imagen API\n(Image Key 2)" as img_api2 {
    [Image Gen 5]
    [Image Gen 6]
    [Image Gen 7]
    [Image Gen 8]
  }
}

node "Flutter App" {
  [GenerativeAIService] as service
}

service --> main_api : "Primary key\n(outline, narrative, audio)"
service --> img_api1 : "Image key 1\n(pages 1-4)"
service --> img_api2 : "Image key 2\n(pages 5-8)"

note right of main_api
  **Rate Limits:**
  - 60 requests/min
  - Used for: 2 calls
    (outline + narrative OR audio)
  - Load: LOW
end note

note right of img_api1
  **Rate Limits:**
  - 60 requests/min
  - Used for: 4 images
  - Concurrent execution
  - Load: MEDIUM
end note

note right of img_api2
  **Rate Limits:**
  - 60 requests/min
  - Used for: 4 images
  - Concurrent execution
  - Load: MEDIUM
end note

@enduml

' ==========================================
' STATE DIAGRAM: STORY GENERATION STATES
' ==========================================
@startuml generation_states
!theme plain
title Story Generation State Machine

[*] --> Idle

Idle --> GeneratingOutline : generateNewStory()

state "Phase 1: Outline" as GeneratingOutline {
  [*] --> CallingGemini
  CallingGemini --> ParsingOutline : API success
  CallingGemini --> OutlineFailed : API error
  ParsingOutline --> OutlineComplete : Valid JSON
  ParsingOutline --> OutlineFailed : Parse error
  OutlineFailed --> [*] : Use fallback story
  OutlineComplete --> [*]
}

GeneratingOutline --> ParallelGeneration : Outline ready

state "Phase 2: Parallel" as ParallelGeneration {
  state fork_parallel <<fork>>
  state join_parallel <<join>>
  
  [*] --> fork_parallel
  
  fork_parallel --> GeneratingNarrative
  fork_parallel --> GeneratingImages
  fork_parallel --> GeneratingAudio
  
  state GeneratingImages {
    [*] --> BatchSplit
    BatchSplit --> ImageBatch1 : Key1 (pages 1-4)
    BatchSplit --> ImageBatch2 : Key2 (pages 5-8)
    ImageBatch1 --> UploadImages
    ImageBatch2 --> UploadImages
    UploadImages --> [*]
  }
  
  GeneratingNarrative --> join_parallel : StoryModel
  GeneratingImages --> join_parallel : List<imageUrls>
  GeneratingAudio --> join_parallel : audioUrl
  
  join_parallel --> [*]
}

ParallelGeneration --> Assembling : All tasks done

state "Phase 3: Assembly" as Assembling {
  [*] --> CombineResults
  CombineResults --> CacheToFirestore
  CacheToFirestore --> [*]
}

Assembling --> Complete : Story ready
Complete --> Idle

note right of GeneratingOutline
  **Progress:** "Creating story structure..."
  **Time:** ~10 seconds
end note

note right of ParallelGeneration
  **Progress:** "Generating content..."
  **Time:** ~40-50 seconds (max of 3 tasks)
  **Graceful Degradation:**
  - Images fail → continue without
  - Audio fail → continue without
  - Narrative fail → fallback story
end note

@enduml