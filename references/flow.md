```mermaid
graph TD
    %% Global Styles
    classDef input fill:#ADD8E6,stroke:#333,stroke-width:1px
    classDef output fill:#90EE90,stroke:#333,stroke-width:1px
    classDef error fill:#FFE4E1,stroke:#FF0000,stroke-width:2px

    Start((Start)) --> Launch[Launch App]
    
    subgraph Login_Module [1. Login Module Client-Side]
        Launch --> Auth{Authenticate with Firebase Auth}
        Auth -- No --> LoginFail[Msg: Login Failed]:::error
        LoginFail --> Detach1[Stop]
        
        Auth -- Yes --> Mode{Current Mode?}
        
        Mode -- Parent Mode --> ParentFlow
        Mode -- Child Mode Active --> ChildReq{User requests Parent Mode?}
        
        ChildReq -- No --> ChildFlow
        ChildReq -- Yes --> PIN{Prompt for PIN: Valid?}
        PIN -- Yes --> ParentFlow
        PIN -- No --> PINError[Msg: Incorrect PIN / Stay in Child Mode]:::error
        PINError --> ChildFlow
    end

    %% PARENT WORKFLOW
    subgraph Parent_Workflow [Parent Workflow]
        ParentFlow[Parent Entry] --> ProfileCheck{Profile needs update?}
        
        subgraph Chatbot_Module [2. Chatbot Module]
            ProfileCheck -- Yes --> Onboarding[Start Chatbot Onboarding<br/>Input: Mother Tongue, Values, Trip]:::input
            Onboarding --> AIDemo[AI Creates Content Demo]
            AIDemo --> APISuccess{API Success?}
            APISuccess -- No --> AIError[Msg: Network/AI Error]:::error
            APISuccess -- Yes --> Preview[Show Preview to Parent]
            Preview --> Satisfied{Parent Satisfied?}
            Satisfied -- No --> AIDemo
            Satisfied -- Yes --> GenBuffer[Generate initial buffer & Save to Firestore]
            GenBuffer --> ParentSplit
        end
        
        ProfileCheck -- No --> ParentSplit{Parallel Tasks}

        ParentSplit --> SummaryMod
        ParentSplit --> InteractionMod

        subgraph Summary_Module [6. Summary Module]
            SummaryMod[Fetch Child Log Data<br/>Input: Metrics + Artwork]:::input --> CalcProgress[Calculate progress locally]
            CalcProgress --> UpdateDash[Update Dashboard UI]
        end

        subgraph Interaction_Module [7. Interaction Module]
            InteractionMod[Parent requests Bonding Mode] --> FetchTopics[Fetch recent topics]
            FetchTopics --> GenPrompts[Generate Conversation Prompts]
            GenPrompts --> ConfirmSession{Confirm Session?}
            ConfirmSession -- Yes --> FocusCheck[UX: Put down phone check]
            FocusCheck --> DNDPerm{Request DND Permission}
            DNDPerm -- Yes --> StartTimer[Start 15-min Timer & Show Points]
            DNDPerm -- No --> FocusLimit[Msg: Focus Mode Limited]:::error
            FocusLimit --> StartTimer
        end
    end

    %% CHILD WORKFLOW
    subgraph Child_Workflow [Child Workflow]
        ChildFlow[Child Entry] --> StartupCheck{Internet & GPS Available?}
        
        subgraph Location_Logic [3. Location Logic]
            StartupCheck -- Yes --> GoogleAPI[Query Google Places API]
            GoogleAPI -- Success --> DetectVenue[Detect Venue Type: e.g. Restaurant]
            GoogleAPI -- No --> LocFallback[Fallback: General Mode]:::error
            StartupCheck -- No --> OfflineFallback[Fallback: Offline Mode]:::error
            
            DetectVenue --> ContentMgr
            LocFallback --> ContentMgr
            OfflineFallback --> ContentMgr
        end

        subgraph Content_Manager [4. Content Manager]
            ContentMgr[Check Ready Sessions in Buffer] --> SpecialContext{Special Context Detected?}
            
            SpecialContext -- Yes --> ContextGen[Background: Generate & Inject Context Session]
            SpecialContext -- No --> BufferCount{Buffer Count < 3?}
            
            BufferCount -- Yes --> BackgroundGen[Background: Refill Buffer]
            BufferCount -- No --> BufferCheck{Buffer Empty?}
            
            ContextGen --> PlaySession
            BackgroundGen --> PlaySession
            
            BufferCheck -- Yes --> EmergencyGen[Emergency: Force Generate 1 Session]:::error
            BufferCheck -- No --> PlaySession
            EmergencyGen --> PlaySession
        end

        subgraph Gaming_Module [5. Gaming Module]
            PlaySession[Fetch Session at Index 0] --> RenderUI[Set Volume & Render Game UI]
            RenderUI --> GameType{Game Type == Draw & Guess?}
            
            GameType -- Yes --> Draw[Child Draws & Capture Bitmap]
            Draw --> NetCheck{Internet Available?}
            NetCheck -- Yes --> GeminiAI[Gemini Multimodal: Guess Drawing]
            NetCheck -- No --> DrawFallback[Fallback: Good Job!]:::error
            
            GeminiAI --> SaveLog
            DrawFallback --> SaveLog
            
            GameType -- No --> Standard[Standard Interaction]
            Standard --> SaveLog
            
            SaveLog[Save Game Log<br/>Output: Score, Time, Drawing URL]:::output
        end
    end

    UpdateDash --> End((End))
    StartTimer --> End
    SaveLog --> End
```