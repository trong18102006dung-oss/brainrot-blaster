---
title: "UNIVERSAL AI GAME DEVELOPMENT WORKFLOW"
subtitle: "Quy trình làm game bán tự động bằng AI agent — áp dụng cho mọi game engine"
author: "Community Edition"
date: "14/10/2026"
lang: vi-VN
---

# UNIVERSAL AI GAME DEVELOPMENT WORKFLOW

**Quy trình bán tự động, đa agent, không phụ thuộc game engine**  
**Phiên bản:** 1.0 · **Đối tượng:** indie developer, nhóm nhỏ, technical artist, game designer và đội làm game dùng AI.

> **Mục tiêu:** Người làm game đưa ý tưởng, phạm vi và tiêu chí duyệt; hệ thống AI lập kế hoạch, phân việc đúng năng lực, thực thi qua công cụ có quyền truy cập, kiểm tra bằng chứng, sửa lỗi và bàn giao build/asset. AI không được tự nhận đã làm việc khi chưa có artifact hoặc kết quả kiểm chứng.

**Trạng thái tài liệu:** Khung vận hành tham khảo có thể triển khai từng phần. Đây **không phải** sản phẩm tự động cài đặt sẵn, và không có một kết nối AI–Desktop–CLI–Editor duy nhất hoạt động trên mọi hệ điều hành / engine.

## 01 · Tư duy cốt lõi

Workflow không lấy tên model hay game engine làm trung tâm. Đơn vị nền tảng là **Task → Owner → Artifact → Evidence → Approval**.

1. **Human-in-the-loop đúng chỗ.** Chủ dự án quyết định creative direction, scope, ngân sách và thay đổi lớn; AI thực hiện các bước đã được cho phép.
2. **Một nguồn sự thật.** GDD, design lock, reference, repository và decision log có thứ tự ưu tiên công khai; hội thoại chỉ là giao diện nhận yêu cầu.
3. **Độc lập engine.** Quy trình dùng cùng hợp đồng công việc, chỉ thay adapter để thao tác Unreal, Unity, Godot hoặc engine tự phát triển.
4. **Code worker chỉ làm code.** Worker chạy CLI chỉ nhận implementation, test, refactor, tool script hoặc tác vụ kỹ thuật trên text/source. Art, animation, level và thao tác Editor do người/creative tool/Editor specialist dưới sự điều phối của Manager thực hiện.
5. **QA là bước bắt buộc, QA agent là tùy chọn.** Manager có thể kiêm QA với chủ dự án, nhưng không được bỏ yêu cầu kiểm thử và bằng chứng.
6. **Không đồng thời sửa cùng tài nguyên.** Tài nguyên binary, scene, prefab, blueprint, `.uasset` hoặc `.tscn` chỉ có một writer tại một thời điểm trừ khi chứng minh merge an toàn.
7. **Không tự chạy hành động phá hủy.** Merge nhánh bảo vệ, xóa asset diện rộng, publish, chi tiền hoặc thay đổi direction cần duyệt theo chính sách dự án.

## 02 · Kiến trúc nhân sự AI

| Lớp | Vai trò | Quyền hạn và đầu ra |
|---|---|---|
| **Director / Owner (người)** | Đưa mục tiêu; chốt GDD/art; duyệt thay đổi lớn; nghiệm thu trải nghiệm | Scope, reference được duyệt, quyết định cuối |
| **Manager / Orchestrator (AI)** | Đọc dự án, nghiên cứu tool/ref, lập dependency DAG, phân công, theo dõi ngân sách, sử dụng Editor qua công cụ đã kết nối | TaskSpec, lịch giao việc, trạng thái, biên bản duyệt |
| **Coding Worker (AI CLI)** | Chỉ tác vụ code: game logic, công cụ import, test, CI, editor scripts, dữ liệu cấu hình bằng text | Source diff, test, build log, handoff |
| **Creative / Editor lane (người hoặc tool chuyên dụng)** | Art research, concept, animation, VFX, UI, scene composition; Manager điều phối thao tác qua GUI/MCP/API nếu có | Reference lock, source assets, Editor artifact, preview |
| **QA role (tùy chọn agent)** | Kiểm tra yêu cầu, regression, hình ảnh/animation/runtime; quyền read-only và quyền ghi report | QA report, screenshot/video, PASS/FAIL |
| **Integrator (có thể do Manager đảm nhiệm)** | Tổng hợp artifact, chạy pipeline build, kiểm tra trạng thái Git, chuẩn bị bàn giao | Candidate build, commit, changelog; không tự merge protected branch |

**Phân biệt role và agent:** Role là trách nhiệm phải hoàn thành; agent là phương tiện thực thi. Nhóm một người có thể dùng một Manager làm nhiều role, nhưng mỗi role vẫn cần đầu ra và gate riêng. Không cần khởi chạy 6–9 agent cùng lúc.

### Luồng điều phối chuẩn

**Director → Manager → {Coding Worker | Creative/Editor tools} → QA gate → Integrator → Build/Asset nghiệm thu → Director.**

Task độc lập có thể song song. Task phụ thuộc phải tuần tự: kỹ năng gameplay được chốt trước animation; animation thực tế được kiểm tra trước khi khóa VFX; integration chỉ sau QA.

## 03 · Bộ công cụ và hai chế độ triển khai

| Thành phần chức năng | Mức tối thiểu (MVP) | Mở rộng (khi có) |
|---|---|---|
| Giao diện Manager | Chat AI có thể đọc tài liệu, nhận prompt và phản hồi | Desktop app với computer use và app/MCP connector hoạt động thật |
| Coding Worker | CLI AI hoặc IDE coding agent có truy cập repo | CLI router nhiều model/provider, nhiều worker có phân quyền |
| Kết nối Manager → Worker | Giao việc bằng file JSON/Markdown, copy lệnh hoặc issue Git | Bridge local có xác thực, hàng đợi task, trạng thái và log |
| Repository | Git + nhánh task, lưu data/text, branch protection | GitHub/GitLab PR, review, CI, Git LFS cho binary lớn |
| Editor | Mở engine thủ công, chạy project và kiểm tra artifact | Editor scripting/plugin/MCP/UI automation có xác minh quyền |
| QA | Unit/test script + checklist thủ công + screenshot | CI, playmode tests, visual regression, telemetry tự động |
| Knowledge | `/docs`, design locks, task log trong repo | Search/index tài liệu, artifact registry, cost/dashboard |

**Khởi đầu khả thi nhất:** Manager + 1 Coding Worker + Git + checklist QA. Chỉ thêm bridge, multi-provider hoặc Editor automation khi mỗi thành phần đã pass smoke test.

### 03.1 · Cấu hình Claude Desktop + Claude Code CLI (một phương án, không bắt buộc)

Ghi chú nguồn đề xuất Manager hoạt động trên desktop để tận dụng computer use/MCP; coding worker nhận task trong Claude Code CLI, có thể dùng OmniRoute hoặc router tương đương. Đây là **lựa chọn kiến trúc**, không phải khả năng liên thông mặc định.

- Cài CLI và kiểm tra nó hoạt động **độc lập** với project test; nếu dùng OmniRoute, cấu hình provider/model theo tài liệu router đang sử dụng.
- Đối với Desktop, xác minh công cụ nào thật sự đọc được repo, điều khiển editor, gọi CLI hoặc tương tác với bridge. Không suy ra việc có Desktop là có quyền gọi terminal.
- Tạo bridge chỉ sau khi xác định giao thức thực: CLI wrapper, local MCP server, local service hoặc queue bằng file. Test `ping → create task → worker result → Manager acknowledge` trước khi giao task thật.
- Router chỉ quyết định **model xử lý coding task**; không trao quyền tự động cho model chỉnh scene, tạo art direction hay merge main.

### 03.2 · Kiểm tra bridge trước khi sử dụng

| Hạng mục | Tiêu chí PASS |
|---|---|
| Authentication | Bridge chỉ nhận client/command được phép; không nhúng API key trong repo |
| Health | Manager nhận phiên bản bridge, trạng thái worker, engine adapter và đường dẫn worktree |
| Scope | Lệnh bị giới hạn theo allowlist và project root; cấm arbitrary shell nếu chưa được duyệt |
| Task | Một `task_id` được ghi nhận, retry không tạo tác vụ trùng, có timeout/cancel |
| Evidence | Kết quả có exit code, log, artifact path, timestamp; Manager kiểm chứng file tồn tại |
| Failure | Mất kết nối → `BLOCKED`/`PENDING`; không báo `DONE`; vẫn vận hành thủ công được |

## 04 · Vòng đời hoàn chỉnh của một yêu cầu

### Gate 0 — Intake & Source Audit

**Đầu vào:** Một prompt mô tả mục tiêu, game target, engine, điều kiện nghiệm thu, giới hạn (nếu biết).  
**Manager làm:** đọc GDD/decision log/reference hiện tại; xác minh project path, branch, công cụ có thật, build baseline, ownership. Ghi mọi thông tin chưa xác minh là `unknown`.  
**Đầu ra:** Project Brief và Context Snapshot.  
**Dừng để hỏi:** yêu cầu mâu thuẫn với mục đã chốt hoặc cần quyền chưa cấp.

### Gate 1 — Research & Tool Discovery

Manager tìm tài liệu kỹ thuật, skill/MCP/API phù hợp engine, reference về layout/art style/gameplay, license và chi phí. **Không cho AI tự chốt art direction từ ảnh tham khảo**: người phụ trách art chọn hoặc duyệt style/palette/reference lock. Kết quả nghiên cứu phải nêu nguồn, thời điểm kiểm tra, mức độ chắc chắn, kế hoạch thử nghiệm.

**Đầu ra:** Research Memo + Tool Capability Matrix + Ref Board. Công cụ chưa kiểm thử ghi `candidate`, không ghi `available`.

### Gate 2 — Design Lock & Task Planning

Chuyển prompt thành TaskSpec: mục tiêu, out-of-scope, file ownership, dependencies, acceptance tests, budget/timebox, mức rủi ro, owner. Skill/gameplay phải xác định input, state, target, timing, failure/recovery trước khi vẽ animation/VFX. UI phải có interaction flow, reusable component và art tokens.

**Quy tắc duyệt:** Phê duyệt khi thay core loop, monetization, mechanics quan trọng, lore/canon, palette/style lock, kiến trúc khó đảo ngược hoặc phạm vi vượt ngân sách. Bugfix cô lập không phá vỡ có thể tự triển khai theo chính sách.

### Gate 3 — Execution theo lane

**Coding lane:** coding worker nhận duy nhất code task + quyền file rõ ràng; viết thay đổi nhỏ, kiểm tra lint/unit test, đóng gói diff và handoff.  
**Creative lane:** người làm art hoặc công cụ sinh asset tạo theo reference đã duyệt. Manager phụ trách kiểm tra identity/palette/pose; không tự ý đổi style.  
**Editor lane:** thao tác tạo/import scene, prefab/blueprint, animation clip, VFX graph, layout bằng tính năng native của engine khi phù hợp; chỉ dùng code để viết automation hoặc logic thật sự cần thiết.

**Đầu ra:** artifact thực tế (không chỉ mô tả), manifest hoặc source diff, trạng thái kiểm tra cục bộ.

### Gate 4 — QA & Rework

Kiểm theo ba lớp: **static** (file/data/build), **runtime** (hành vi thực thi), **visual/experience** (UI, motion, camera, ánh sáng, VFX). Task về hình ảnh bắt buộc có screenshot/video so với reference ở cùng camera/viewport; task về gameplay phải có test/log/runtime evidence.

QA trả `PASS`, `FAIL`, `PARTIAL` hoặc `BLOCKED` kèm lý do. `FAIL → REWORK → QA`; giới hạn mặc định hai vòng sửa tự động, sau đó escalated. Không cho một agent tự tuyên bố PASS nếu chưa chạy phép thử bắt buộc.

### Gate 5 — Integrate & Deliver

Chỉ tích hợp artifact đã pass gate, kiểm tra working tree, conflict, file ownership, kết quả build/regression. Đưa lên branch integration/PR hoặc staging. Protected main/release/publish chỉ khi đã cấp quyền. Sau integration, Manager gửi **build có thể chạy hoặc asset có thể dùng**, test summary, known issues, link/path bằng chứng.

### Gate 6 — Project Memory

Ghi quyết định đã duyệt vào decision log; ghi lại artifact manifest, changelog, trạng thái task và điều kiện test. Không lưu lịch sử chat thô thay cho hồ sơ dự án. Context phiên tiếp theo được dựng lại từ repo + task state + tài liệu đã xác minh.

## 05 · State machine và hợp đồng bàn giao

`NEW → AUDITED → SPECIFIED → READY → RUNNING → HANDOFF → QA_PASS → INTEGRATING → VERIFIED`

Nhánh ngoại lệ: `QA_FAIL → REWORK → HANDOFF`; `TOOL_UNAVAILABLE → BLOCKED`; thiếu test runtime → `PARTIAL_VERIFIED`; cần thay đổi direction → `WAITING_APPROVAL`.

### Mỗi TaskSpec tối thiểu có

| Trường | Nội dung |
|---|---|
| `task_id`, `title`, `owner_role` | Định danh duy nhất, tên, người chịu trách nhiệm |
| `goal`, `scope`, `out_of_scope` | Ranh giới công việc |
| `inputs`, `source_of_truth` | GDD/ref/commit/file nguồn được dùng |
| `allowed_paths`, `forbidden_actions` | File và quyền được phép thay đổi |
| `dependencies`, `risk_level` | Thứ tự thực hiện và điều kiện cần duyệt |
| `acceptance_criteria`, `verification` | Tiêu chí PASS và lệnh/cách test |
| `evidence_required`, `handoff_to` | Screenshot/log/artifact cần có, người nhận tiếp theo |
| `budget`, `timebox`, `state` | Giới hạn chi phí, thời gian, trạng thái |

**Handoff có giá trị** phải nêu: task_id, file đã sửa, diff/commit, kết quả test, đường dẫn bằng chứng, công việc còn thiếu, blockers, người nhận, trạng thái thực. `completed` không thay thế `verified`.

## 06 · Chính sách phân việc và định tuyến model

Manager chấm từng task theo **độ khó (D), rủi ro (R), chi phí (C), khả năng tool (T)**; lựa chọn route là quyết định có thể kiểm tra, không dựa duy nhất vào nhãn model.

| Task | Route gợi ý | Quy tắc |
|---|---|---|
| Chỉnh format, tool script nhỏ, refactor đơn giản | Fast / economical coding worker | Có test tự động, đường dẫn giới hạn |
| Thiết kế architecture, hệ thống gameplay phức tạp, concurrency | Strong coding worker + independent review | Yêu cầu implementation plan, tests, risk review |
| Research art reference, GDD, hướng UI | Manager + human creative review | AI đề xuất/đối chiếu, người chốt style |
| Animation/VFX/UI scene | Creative/Editor tool dưới Manager | Dùng preview và visual QA, không giao cho CLI coding worker tự tưởng tượng kết quả |
| Multi-file integration, Git, CI | Integrator/Manager theo quyền đã cấp | Log build, checks, không bypass protection |
| Audit độc lập | QA agent hoặc Manager + chủ dự án | Độc lập bằng evidence, không chỉ lặp kết luận của worker |

**Model routing chỉ là cấu hình thay thế được:** ví dụ manager dùng model suy luận mạnh, advisor model dự phòng, coding task khó dùng model coding mạnh, coding task nhỏ dùng combo tiết kiệm. Những tên model/router trong ghi chú ban đầu (ví dụ Opus, Sonnet, GPT, Gemini, OmniRoute) là **ví dụ**, không phải tính năng luôn tồn tại hoặc chuẩn bắt buộc của workflow.

**Tiết kiệm token đúng cách:** đưa brief + contract + file phạm vi liên quan, không đổ cả repository vào context; nén log thành lỗi và đường dẫn; cache decision log/context snapshot; truyền hash/commit và đường dẫn thay vì dán asset; cấm nén mất acceptance criteria/constraint/decision lock.

## 07 · Các dây chuyền chuyên biệt

### 07.1 · Tính năng gameplay

`Idea → Gameplay spec → State/events/data → Code worker → Engine bind → Runtime QA → Integration`.

Bắt buộc: expected result, trạng thái, input, event timing, hệ quả tới save/load/network, edge cases và test. Không thiết kế hiệu ứng trước khi biết logic kích hoạt.

### 07.2 · UI/UX

`User flow → Ref & design tokens approved → Component spec → Reusable scene/widget/prefab → Data binding → Visual QA → Integration`.

Không tạo một UI bản sao cho từng item/character. Dùng template/component có data-driven binding, kiểm responsive, text overflow, controller/touch navigation nếu có.

### 07.3 · Art, animation, VFX

`Art brief → Research & reference lock → Source asset → Review → Animation (nếu có) → Animation QA → VFX intent/binding → Editor import → Runtime visual QA`.

Game nào dùng sprite cần kiểm frame border, alpha, padding, pivot, FPS, state machine. Game dùng skeletal/3D cần kiểm rig, retarget, root motion, sockets, event markers. VFX gắn event + anchor coordinate space + lifetime rõ; không dựa vào việc “trông đúng trong một frame”. **Kỹ thuật thay đổi theo game, không hardcode một workflow sprite cho mọi dự án.**

### 07.4 · Level / cinematic / horror / môi trường

`Beat sheet → Spatial plan → Lighting/audio refs approved → Blockout → Scripted event/AI → Playtest → Pacing & performance QA → Integration`.

Manager phải yêu cầu video playthrough, trigger conditions, fail/retry routes, save checkpoint và kiểm tra tương tác trong game thay vì chỉ ảnh tĩnh đẹp.

### 07.5 · Sửa bug và tối ưu

`Reproduce → Baseline capture → Root-cause category → Minimal fix → Same-scene A/B test → Regression → Integrate`.

Optimization không được tuyên bố thành công nếu không có FPS, frame time, memory, load time hoặc chỉ số liên quan đo trước/sau trên cùng môi trường.

## 08 · Adapter layer: áp dụng cho nhiều engine

| Nhu cầu | Unreal Engine | Unity | Godot | Engine custom |
|---|---|---|---|---|
| Scene & content | Level, Blueprint, UMG, DataAsset, Editor Utility | Scene, Prefab, UI Toolkit/uGUI, ScriptableObject, Editor scripts | Scene `.tscn`, node, Control, Resource, `@tool`/EditorPlugin | Entity/component, editor/scene format riêng |
| Gameplay code | C++ / Blueprint (tùy hệ thống) | C# / visual scripting nếu dự án dùng | GDScript / C# / GDExtension | Ngôn ngữ và API của engine |
| Animation/VFX | Animation tools, Niagara, Sequencer | Animator/Timeline/Visual Effect Graph hoặc particle | AnimationPlayer/Tree, GPUParticles/CPUParticles | Timeline/VFX renderer riêng |
| Automation | Commandlet, Editor scripting/automation API | Batch mode, EditMode/PlayMode tests, editor APIs | Headless/editor CLI, scripts, test framework theo dự án | CLI/test/build script do team cung cấp |
| Đánh giá runtime | PIE/packaged build | Play Mode/player build | Run scene/exported build | Chạy target executable/device |

Tên công cụ chỉ là **ví dụ engine-native**; khả năng điều khiển bằng MCP/API phụ thuộc plugin/phiên bản/OS của từng dự án. Adapter phải công khai bốn hàm tối thiểu: `inspect_project`, `apply_change`, `run_validation`, `capture_evidence`. Nếu hàm không có, Manager chuyển sang manual handoff và đánh dấu limitation.

### Cấu trúc repo phổ quát (gợi ý)

```text
project/
  docs/PROJECT_BRIEF.md
  docs/DECISIONS.md
  docs/ART_DIRECTION.md
  docs/PRODUCTION_SOP.md
  agents/ROLES.md
  tasks/TASK-0001.spec.json
  handoffs/TASK-0001.handoff.json
  reports/qa/TASK-0001.md
  assets/source/             # nếu team quản lý source trong repo
  tools/                     # scripts, CLI wrapper, adapters
  engine-project/            # game project hiện có; không bắt buộc đổi layout
```

**Không ép dự án hiện hữu đổi thư mục.** Chọn path phù hợp sau audit; binary lớn dùng hệ thống lưu trữ/LFS phù hợp và không đưa bí mật/token vào repo.

## 09 · Git, quyền ghi và đồng thời

- Chỉ một owner sửa một nhóm file hoặc tài nguyên binary tại một thời điểm. Hai coding worker có thể chạy song song khi vùng file tách biệt và merge được.
- Trước mỗi task: ghi branch/worktree, commit baseline, `git status`, danh sách file quyền ghi và file cấm đụng.
- Worker không được `git add .` hoặc commit file ngoài scope; không reset/force-push/xóa asset diện rộng nếu thiếu quyền.
- Main/release protected; công việc đi qua branch/PR hoặc worktree chính sách team. Worktree là lựa chọn, **không** được tạo mới theo mặc định nếu team đã có worktree test ổn định.
- GitHub/GitLab là lớp remote/review; có thể dùng Git local hoàn toàn. Git LFS cần setup/kiểm quota riêng với project chứa binary.

## 10 · QA contract: thế nào mới là DONE?

| Gate | Ví dụ evidence | Kết quả không đủ |
|---|---|---|
| Static | Unit tests, file validation, lint, compile logs | “Code nhìn ổn” |
| Engine | Import/scene/script load không lỗi; build/PlayMode/PIE | Compile pass nhưng chưa mở game |
| Runtime | Video hoặc log thể hiện feature chạy, input/edge case | Screenshot một hình duy nhất |
| Visual | Ảnh/video cùng viewport với reference, kiểm UI/motion/color/anchor | “Đã sinh asset” |
| Regression | Test lại luồng liên quan, không phá chức năng cũ | Chỉ test đúng chỗ vừa sửa |
| Delivery | Artifact tồn tại, path/commit hợp lệ, owner duyệt theo policy | Tin nhắn “DONE” |

**QA agent là optional; QA gate là mandatory.** Với nhóm nhỏ, Manager tự chạy checklist rồi chủ dự án xem ảnh/video hoặc build. Nếu một phép thử không thể chạy, ghi `NOT_RUN` và giải thích; không được tính thành PASS.

## 11 · Bảo mật và khả năng kiểm soát

- Principle of least privilege: quyền đọc trước, mở quyền ghi theo TaskSpec; giới hạn project root và command allowlist cho bridge.
- Key/password/token lưu ở secret store / biến môi trường; không gửi vào prompt hay commit. Không upload source hoặc asset bản quyền lên dịch vụ ngoài nếu không có quyền.
- Những hành động **phải yêu cầu xác nhận**: xóa hàng loạt, overwrite asset nguồn, thay đổi kiến trúc lõi, merge main, push release, triển khai công khai, mua dịch vụ, gửi dữ liệu nhạy cảm ra ngoài.
- Log vừa đủ audit: ai/agent nào làm, task_id, model/router lựa chọn, công cụ được gọi, kết quả, commit, evidence; tránh lưu dữ liệu cá nhân không cần thiết.
- Giữ manual fallback và khả năng dừng/cancel task; vòng retry phải có giới hạn để tránh tốn token và phá dữ liệu.

## 12 · KPI và ngân sách

Theo dõi theo tuần: tỷ lệ task QA pass lần đầu, tỷ lệ handoff đủ evidence, số vòng rework, thời gian prompt→verified, số blocker do tool/bridge, số bug regression, thời gian build, FPS/frame time/memory/loading nếu có, token/API cost và số quyết định Owner phải can thiệp.

**Không đặt KPI “đạt” nếu chưa có baseline.** Mục tiêu của automation là giảm thao tác tay, không phải tối đa hóa số agent hay số lệnh chạy.

## 13 · Lộ trình áp dụng cho một dự án bất kỳ

| Mốc | Việc thực hiện | Điều kiện hoàn thành |
|---|---|---|
| **Bước 1 — Audit** | Manager đọc repo, engine version, build command, các tool có quyền thật | Có Capability Matrix và baseline |
| **Bước 2 — Contracts** | Cài TaskSpec + Handoff + Decisions + QA report | Một task có đường truy vết đầy đủ |
| **Bước 3 — Single-worker pilot** | Giao một bugfix nhỏ cho CLI coding worker | Diff, test, QA và rollback được |
| **Bước 4 — Editor lane** | Chạy một thao tác editor/import/scene nhỏ bằng native tool hoặc thủ công có checklist | Có screenshot/runtime proof |
| **Bước 5 — Orchestration** | Nối bridge nếu cần; Manager giao, đợi, kiểm chứng, route rework | Ping/task/result/cancel/fail đều xử lý được |
| **Bước 6 — Scale** | Thêm model route, QA agent và song song task độc lập | Không tranh file, chi phí đo được, gate không bị bỏ qua |

### Ví dụ: prompt làm một tương tác nhặt vật phẩm

**Prompt Owner:** “Thêm vật phẩm có thể nhặt, hiển thị trong inventory; khi nhặt thì item biến mất ở level và có thể lưu/khôi phục. Không tự đổi UI art style hiện tại.”

**Manager:** Audit hệ thống inventory/save/UI, viết acceptance và phân nhiệm: coding worker implement pickup + save logic, Editor lane gắn prefab/scene/nút UI, QA test pickup/reload/duplicate pickup, Integrator build. Nếu engine adapter không thao tác Editor được, Manager tạo step-by-step manual handoff và không báo toàn bộ tính năng VERIFIED trước khi chạy thử.

**QA PASS khi:** Nhặt một lần có UI update; nhặt lại không nhân đôi; save/reload giữ trạng thái; không mất input; có clip runtime và build/test log. Test không chạy phải ghi PARTIAL.

## 14 · Prompt mẫu: Manager bootstrap

```text
Bạn là AI Game Production Manager cho một dự án game chưa biết engine.
Bắt đầu bằng read-only audit: repo, GDD, decision log, art references, engine,
OS, branch, build/test commands, editor automation, MCP/bridge, permissions.
Không giả định tool nào đã kết nối. Phân biệt VERIFIED / CANDIDATE / UNAVAILABLE.

Mỗi yêu cầu của Owner phải chuyển thành TaskSpec với scope, owner, allowed paths,
dependencies, acceptance criteria, evidence, risk và budget. Chia lane:
- CLI Coding Workers: CHỈ code, scripts, tests, source/data kỹ thuật.
- Creative/Editor: Manager điều phối bằng tool hợp lệ hoặc handoff cho người.
- QA: bắt buộc có bằng chứng, có thể do Agent hoặc Manager + Owner đảm nhiệm.

Chỉ giao task khi các dependencies đã đạt gate. Không sửa protected branch,
không thay creative/design lock, không báo DONE khi chưa có artifact/runtime QA.
Sau mỗi task ghi Handoff, QA Report, Decision Log nếu có phê duyệt.
Trước tiên trả capability matrix, kế hoạch pilot an toàn và những blockers thật.
```

## 15 · Prompt mẫu: bắt đầu một task

```text
Mục tiêu: [FEATURE / BUG / CONTENT].
Game engine: [NAME + VERSION hoặc UNKNOWN].
Scope: [PHẠM VI].
Không được thay đổi: [LOCKS / FILES].
Tiêu chí nghiệm thu: [HÀNH VI + EVIDENCE].
Ưu tiên: [QUALITY / SPEED / COST].

Hãy kiểm tra trạng thái dự án hiện tại, tạo TaskSpec, phân role phù hợp,
chạy các bước trong phạm vi quyền đang có, QA và bàn giao artifact.
Chỉ hỏi khi có quyết định thiết kế/chi phí/quyền truy cập quan trọng.
```

## 16 · Anti-patterns: những lỗi phải tránh

1. **“Mọi việc để một coding agent làm.”** Agent code không thể bảo đảm art direction, motion timing hay trải nghiệm Editor chỉ qua diff.
2. **“Có MCP tức là đã điều khiển được Editor.”** Phải smoke test khả năng đọc, sửa, undo, import, run, capture.
3. **“Chạy càng nhiều agent càng nhanh.”** Song song khi dependency và file ownership cho phép; nếu không sẽ tăng conflict và chi phí.
4. **“Build thành công là xong.”** Visual, runtime và regression vẫn có thể fail.
5. **“Nén prompt càng nhiều càng tiết kiệm.”** Nếu mất creative lock/acceptance, rework tốn hơn.
6. **“Mỗi phiên chat nhớ mọi thứ.”** Dùng source of truth lưu trong repo, không phụ thuộc context của model.
7. **“Copy config model của người khác sẽ chạy.”** Router, quota, tên model, permission, tính năng Desktop/CLI đều khác nhau theo thời điểm và tài khoản.

## 17 · Phụ lục: checklist trước khi chia sẻ/triển khai

- [ ] Đã chọn Director, Manager, coding worker và QA owner.
- [ ] Có nguồn sự thật cho GDD, art reference, decision log, repo.
- [ ] Có capability matrix xác minh tool thực tế.
- [ ] Có test project nhỏ và baseline working build.
- [ ] Có TaskSpec/Handoff/QA template và nơi lưu evidence.
- [ ] Có quy tắc model routing, budget và retry limit.
- [ ] Có branch protection/file ownership và rollback.
- [ ] Có quy trình Owner duyệt creative/design/release.
- [ ] Có fallback khi không có MCP hoặc bridge.
- [ ] Đã chạy pilot end-to-end, không chỉ dựng sơ đồ.

---

**Ghi chú nguồn và phạm vi:** Tài liệu này chuẩn hóa hai nguồn đầu vào: bản ghi chú setup/workflow của người xây dựng (Manager trên Desktop, bridge xuống CLI, OmniRoute, coding-only workers, QA tùy chọn) và bộ AI Game Factory v1 từ dự án game 2.5D (task contracts, stages, QA, Git, integration). Các gate, adapter layer, security checklist và ví dụ đa-engine là phần khái quát hóa đề xuất để chia sẻ; không chứng minh rằng mọi tính năng đã được cài đặt hoặc tương thích sẵn với từng engine.
