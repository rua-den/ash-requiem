# ASH REQUIEM · Dot tiếp quản PR #106 · 27/12/2026

**01:20 ICT:** Huy duyệt cả sáu lane xử lý phần còn lại của Part I. Tiếp đúng `codex/part1-repair` (PR [#106](https://github.com/rua-den/ash-requiem/pull/106)), không ghép chồng draft VI #105, không xây lại campaign. Main `1a4c18a390583b29147fab239ac117cbf885052f` vẫn I–V, 5/8 ấn và 2/6 mốc Dot IV–finale đã merge. Source đầy đủ Part I nằm trên PR106. **Visual HOLD**, không tự nhận Huy đã duyệt art VI; `game/campaign/gharoth/art/loam.gdshader` không thuộc phạm vi sửa, không thay bằng cách sửa tương đương nơi khác.

## Baseline đã đối chiếu trước khi viết

- HEAD Codex `290608833815236874ba224b086101b11f2123ac`, tree `683bdb611f108a57cc2e8b276f2d6536e8649529`; direct fetch và worktree mới detached. Main vẫn đúng SHA nêu trên. Handoff [DOT_PROMPT.md](../../../DOT_PROMPT.md) và [NEXT_SESSION.md](../../NEXT_SESSION.md) khớp; Huy xác nhận Dot nhận lượt trở lại, không tiếp tục một Codex lane trùng file. Worktree b062/OC review và nhánh chuyển giao c4e85fb được giữ nguyên.
- Canonical Linux **234/234** trên synthetic merge `36e5bacf0221b8adbd9db70e989a295ec84398b7` ([CI 51961092500](https://github.com/rua-den/ash-requiem/actions/runs/51961092500)), hai parent main + 2906088. QA fetch object và so tree đúng `683bdb61…`, diff rỗng; vì vậy chứng cứ *tree-equivalent*, không nói CI checkout trực tiếp 2906088. Exact fresh 15/15 input journey [51961089330](https://github.com/rua-den/ash-requiem/actions/runs/51961089330), FINAL_VERIFIED, tám ấn, order thủ công, cold title chín file không đổi. QA tải artifact trước expiry, đối chiếu checksum `c544a3b1f6dd99c45dc86f62a1f57ae894bc60d5ac92dad96e9e31c3beab33dc`, 19 thành viên (15 log, editor log, receipt, 720p/1080p), không save. Receipt SHA256 `1c0c9b88e53b294562bc2c6185e7a68466e11b7d14fc775c40e385654c6b083f`.
- OC chạy validator: OK. `run_frozen.py --revision 2906088… --plan`: 15 bước, 11 driver, 6 capsule hash; chỉ kiểm công thức, chưa phải gameplay mới.
- Exact loam SHA256 `61c011cbd690a98879a9141f79b01eb8a1d9d392363110826bee2bbe403853b1`, không khác #105. Không đụng cấu hình team Codex, cache, settings/save thật.

## Lanes và lease (model theo roster Huy đã duyệt; không suy đoán backend/quota)

| Lane | Effort yêu cầu | Tài sản sở hữu / nội dung | Trạng thái ban đầu |
|---|---|---|---|
| OC · `gpt-6.2-astra` | ultra | Nhánh tích hợp, scope/lease, ledger và gộp các commit; remote writer duy nhất | baseline verified |
| Advisor | ultra | OC05 camera A4, chẩn đoán hình học và regression local | làm |
| Design | max | OC12 Results, OC15 nhịp truyện, OC17/19 title và chữ; `results_screen`, `main_menu`, tutorial presentation, story data; `_finish` summary duy nhất nếu cần | làm |
| UI/UX · Visual | max | OC06/14 vùng art và rig presentation đã cấp; không loam, không route physics/camera | làm |
| Development | high | OC07/11/13 route/HUD badge/audio/ending state, checkpoint receipt; live state read-only, không đổi combat authority | làm |
| Independent QA | ultra | Historical artifact, directed regression, real input, visual proof, canonical and journey exact final; không sửa production | làm |

Các lane có detached worktree riêng, không reset các donor cũ. Tối đa hai Godot job nặng; trao slot trực tiếp, không chạy suite trùng. Các phần `_finish` và VI guard preload được lease hẹp, tách commit. Mọi checkpoint push là fast-forward duy nhất lên `codex/part1-repair`, kiểm lease remote trước khi advance; Git tree local/remote cần bằng nhau. Không merge main/chuyển PR106 khỏi draft khi visual HOLD.

## Ticket ledger tại nhận lượt

| Ticket | Trạng thái ban đầu | Tiêu chí sau sửa |
|---|---|---|
| 01,02,03,04 | Codex đã address | Giữ focus visible trước activate, G riêng Jump, true HP receipt đúng một lần, T04 và wheel/ACK validated |
| 08,09,10,16,18 | Codex đã address | Skips honest, reset controls đúng label, nearest ưu tiên usable, cold complete CTA đúng, slot thừa ẩn |
| 05 | OPEN · Advisor | Actual A4 trước/sau cùng tick/seed, xác định occluder rồi scope sửa; 720/1080, zoom/lock, Lab không đổi |
| 06 | OPEN · Visual, **HOLD mỹ thuật** | VI guard + kết cấu bank/roots (chỉ art không ground), native Morthis comparison; không chạm denied shader, không gán human PASS |
| 07 | OPEN · Dev | Badge đọc charge/window/range/thất bại thật; IV plate counts, VI deadline/roots, VII không lộ chân thật, VIII guard; không sửa rule |
| 11 | OPEN · Dev | Nhạc/track state live & cold tương ứng, fade và khoảng yên final apples, dùng track sẵn có; Dummy state khác nghe thật |
| 12 | OPEN · Design | Results riêng campaign, nói đúng retry/attempt vs totals, no giả kill/reward, Lab unchanged |
| 13 | OPEN · Dev | Accepted transaction mới đổi objective sang receipt/clear; failed state vẫn retry, không gợi thao tác cũ sau order/case/rescue |
| 14 | OPEN · Visual | Ảnh motion thực J/K/O/air/companion; đo contact/tip/trail trước khi sửa; tránh thay hit timing/collision |
| 15 | OPEN · Design | Tăng chiều sâu qua actual optional authored beat và vị trí đã có, không ép grind/thay seal gate; đo/review pacing trung thực |
| 17,19 | OPEN · Design | Brand đúng campaign modes, chữ/key hint safe area 1024/720/1080, không hứa release/version mới |

**9/19 đã address trước Dot; 10/19 còn open.** Đếm “verified closed” chỉ khi có evidence của chính ticket, không nhân 234 smokes thành số lỗi đóng. [19 repro gốc](OC_CRITICAL_PLAYTEST.md). Cuối lượt cần validator, exact final independent QA, Linux canonical, 15-step fresh input, Lab20 parity, native comparison, và owner visual approval. Windows/physical pad/FPS GPU/hearing/human taste NOT_RUN. Không tag/export.

## Increment 1 · OC05 scoped native PASS, final integrated gate pending · 01:36 ICT

- Preserved the owner's independently requested historical [visual HOLD gallery](Ash-Requiem_Part-I_Visual-HOLD.html) from remote `9ca1064a` (doc-only delta; same product as 2906088), then published `[skip ci]` docs checkpoint `20be1111` with the [historical exact Codex test artifact](evidence/codex-2906088/README.md). Fetch-back verified empty local/remote diff and original artifact hash. No runtime or main/draft VI change from that checkpoint.
- Advisor product `33cfc4c24c7eb57e55cabc26ba8437f8c0e2f85d`: actual A4Cover center-ray hit t3690–3759 collapsed boom 26.1→0.4m; near plane sliced terrain. Local opt-in cover RID applied to camera query + paired imported visual translucent only while obstructing; genuine body/collision untouched, all ordinary blockers authoritative, Lab behavior unchanged. Three focused native camera smokes PASS. Real before/after full I 720p &1080p: 12134 ticks, 185 hit receipts, 46 boss hits, one genuine defeat/Retry; each fresh run writes own run_id, other save content identical. 95 sampled A4 poses minimum boom 26.1m after fix. Physical wheel min5/max24 and Q lock id213 variants to t4125, 120 HP, 57 hits & restored pillar. OC independently viewed both actual matched default t3720 frames; clipping gone. [Evidence](evidence/oc05-camera/README.md), [raw photos and logs](evidence/oc05-camera/). Source cherry-picked to integration `48b4c5e094896839843c570fd01f7193acf84cf9`; changed camera subtree/terrain file/smoke exactly identical to tested donor, validator and diff-check PASS. No claim yet of new whole integrated 234+ canonical or final fresh chain. **10/19 addressed including historical nine; 9 remain open**, final integrated independent gate pending even for this scoped PASS. Visual HOLD VI unchanged.
