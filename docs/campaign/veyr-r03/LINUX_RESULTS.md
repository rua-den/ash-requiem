# Veyr R03 · Nghiệm thu Linux

Mã gốc `6c35c852750801cb7bd9d85a433c58ed4bd5f079` trên main. Nhánh duy nhất được đẩy là `work/veyr-r03-integration`. Godot 4.8 stable `6b1d9928d`, Blender 4.3.2 trên Linux.

## Cách chơi

Chọn Campaign. Dùng G hoặc D-pad xuống theo gợi ý trên màn hình. Nếu phím đã được gán cho tác vụ khác, xem phím trống mà game hiển thị. Đi qua một trong hai ngưỡng sau CPR. Một vạch xanh dẫn đến cống nước A, hai vạch vàng dẫn đến cầu B. Tời cầu nằm bên phải. Ở sân chung, dùng tời phía đông trước khi hạ lính búa. Chốt phía sân mở lối tắt về ngã rẽ. Vòm phía bắc cho đi lại giữa hai bản đồ.

Trong lò chuông, xem nhịp búa trước khi vào, tắt máy, rồi chọn ghé kho hoặc đi tiếp. Chủ động mở cửa đỏ để gặp Varkhan. Sau khi thắng, game lưu Ấn I rồi mới phát cảnh hạ cờ. Replay bắt đầu lượt mới. Retry giữ phần đã hoàn thành.

## Những gì đã kiểm tra

| Tuyến | Bỏ kho | Vào kho K |
| --- | ---: | ---: |
| A | 34 | 37 |
| B | 34 | 37 |
| A rồi ngược B | 42 | 45 |
| B rồi ngược A | 42 | 45 |

Số liệu tính cả Varkhan. Hai bài `veyr_orders` đi qua trigger thật, dùng đòn kết liễu qua HitReceiver để kiểm tra ID, kết chương, mở lại save và chống nhân thưởng. Các bài này đặt nhân vật gần ngưỡng nên không đo thời gian hoàn thành của người chơi.

- Hai lượt chạy liên tục từ CP0 qua sân rồi mở chốt về CPR dùng motor thực, không dịch chuyển. A mất 65,40 giây di chuyển và 0,35 giây xử lý giao tranh mô phỏng. B mất 66,75 giây và 1,52 giây tương ứng. Mỗi lượt có 21 đối thủ, không rơi, không mất Kane khỏi khung hình. Bài địa hình kiểm tra cả hai chiều, nhảy và né tám hướng.
- Một lượt kiểm tra riêng dùng W+D và J từ CP0, seed 27, sát thương mặc định. Đến nhóm 01a sau 83 tick, hạ lính trong 105 tick tiếp theo, tương đương 1,75 giây giao tranh ở 60 Hz. Đây là một trận mẫu.
- Retry ở CP0, CPR, CP1, CPX, CP2, giữa A2, trước và sau T01, tại Boss và sau khi quay từ CP2 về Map I. Kiểm tra lỗi ghi save, file tạm bị ngắt, tải lại giữa hai bản đồ và cờ thưởng. Trước CPX, Results gọi điểm vào Map II là CP1. Nhân vật xuất hiện ở cửa vào đúng bản đồ.
- QA độc lập kiểm tra `8537484` với hai smoke di chuyển và hồi sinh, cùng 27 kiểm tra riêng. Đi ngược A4 có hướng dẫn và phát đạn đầu bị trụ chặn, B4 dạy né khiên, A2 không quá hai nguy cơ. Đổi phím không gây trùng thao tác. QA duyệt tiếp chênh lệch đến `44261ab`, chỉ thay công cụ chụp và bản ghi tiến độ.
- Bản chạy đầu của bộ hồi quy gặp lỗi biên dịch khi Lab nạp arena trước AudioDirector. Hai chỗ phát âm thanh đã chuyển sang lấy autoload lúc chạy. Trên `656cb0d5c45f7d1362f2c5f1ed04bfca1ba0521b`, cả `aerial_framing` và `aerial_route_20` đều đạt. QA độc lập duyệt phần sửa và xác minh lại `aerial_framing`.
- Trên cùng bản sửa, hai bài tuyến đạt 345 và 373 kiểm tra. Bài hồi sinh đạt 107 kiểm tra. Chín mẫu từ lúc gọi Retry đến khi nhận scene mới và đợi thêm năm tick có trung vị 312 ms, khoảng 291–338 ms ở chế độ headless. Thời gian thực tế còn tùy máy và tải nền.

## Chạy lại

Đặt GODOT_BIN trỏ tới Godot 4.8. Chạy từ thư mục gốc. Lệnh chụp ảnh cần màn hình Linux và OpenGL.

```sh
python docs/campaign/veyr-r03/check_r03.py
python scripts/validate_project.py
godot --headless --import
python scripts/run_smokes.py --no-import --jobs 3
godot --headless --fixed-fps 60 --script tests/tools/veyr_walk.gd -- A
godot --headless --fixed-fps 60 --script tests/tools/veyr_walk.gd -- B
godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --disable-vsync --script tests/tools/capture/veyr_r03_capture.gd
```

## Phạm vi còn lại

- B01C dùng hoạt cảnh tạm trong engine. Varkhan quỳ, hạ cờ và hiện ấn đồng. Chưa có cảnh phim hoàn chỉnh trao tận tay và tro ngừng cạnh hoa đỏ. Trạm và Vườn chỉ có quyền mở dựa trên Ấn I. Chương kết thúc ở Results.
- T01 và T03 lưu quyền nhận theo ID. Chưa có hệ tiêu thưởng Campaign. T02 có âm báo đỡ chuẩn. T04 khóa trong bản chơi, thử mở bằng trạng thái R05 riêng trong test. Không dùng ví Lab.
- Lúc import, hai model Quaternius Superhero cũ báo thiếu sáu texture normal hoặc roughness. Giữ nguyên tài sản gốc. Không chạy bản Windows hoặc export.

## Bằng chứng

**Linux headless đạt 138/138** trên `656cb0d5c45f7d1362f2c5f1ed04bfca1ba0521b`. Chạy song song ba tiến trình, 439 giây, không có lỗi script. Validator OK. Kiểm tra dữ liệu đạt 22 nhóm, 45 ID, 5 checkpoint và 4 rương.

**Đồ họa Linux đạt 30/30 ảnh**. [Bảng ảnh 720p](veyr-720.jpg) · [Bảng ảnh 1080p](veyr-1080.jpg). Mỗi bảng thu nhỏ 15 ảnh gốc, lần lượt từ ngã rẽ qua A, B, sân, lò chuông và cảnh hạ cờ. Camera game giữ Kane trong khung khi nhảy và né trên cả hai tuyến. Ảnh dùng trạng thái dàn sẵn theo từng vị trí, có HUD và thao tác nhảy, né qua input. Hai lượt đi bộ liên tục được đo riêng.

Lượt đầu có một kiểm tra hành động không đạt. Công cụ chụp đã đợi tiếp đất trước khi né. Ảnh giữa cầu từng bị cắt do đặt nhân vật trong cổng đóng. Bản cuối dùng tời sau B3 rồi mới đưa nhân vật đến mốc giữa cầu. QA duyệt thay đổi công cụ ở `9fe341a`. Mã game và bộ smoke giữ nguyên từ `656cb0d`.

Trên Mesa llvmpipe chạy bằng CPU, trung vị khoảng cách giữa hai khung hình tại 15 điểm là 579 ms ở 720p và 1102 ms ở 1080p. Phép đo này chỉ mô tả môi trường dựng ảnh Cloud. Chưa đo hiệu năng GPU máy chơi.

```text
VEYR_ORDER A vault=false actors=34 groups=17
VEYR_ORDER B vault=false actors=34 groups=17
VEYR_ORDER AB vault=false actors=42 groups=21
VEYR_ORDER BA vault=false actors=42 groups=21
VEYR_ORDERS vault=false checks=345 failures=0 []
VEYR_ORDER A vault=true actors=37 groups=18
VEYR_ORDER B vault=true actors=37 groups=18
VEYR_ORDER AB vault=true actors=45 groups=22
VEYR_ORDER BA vault=true actors=45 groups=22
VEYR_ORDERS vault=true checks=373 failures=0 []
RETRY CP0 map=1 ms=312.094
RETRY CPR map=1 ms=313.947
RETRY CPR map=1 ms=337.883
RETRY CPR map=1 ms=296.258
RETRY CP1 map=1 ms=305.82
RETRY CPX map=2 ms=297.225
RETRY CP2 map=2 ms=319.479
RETRY CP1 map=1 ms=314.216
RETRY CP2 map=2 ms=291.298
VEYR_RETRY_SMOKE checks=107 failures=0 []
WALK_METRICS branch=A travel_s=65.4 fixture_combat_s=0.35 max_headless_frame_ms=212.633 offscreen_frames=0
VEYR_WALK checks=3 failures=0 []
WALK_METRICS branch=B travel_s=66.75 fixture_combat_s=1.51666666666667 max_headless_frame_ms=206.412 offscreen_frames=0
VEYR_WALK checks=3 failures=0 []
DUEL travel_ticks=83 fight_ticks=105 win_hp=120.0
DUEL checks=1 failures=0 []
```

<details>
<summary>Kết quả từng bài Linux</summary>

```text
PASS  test_runner                exit=0    script_errors=0    13.3s
PASS  aerial_framing_smoke       exit=0    script_errors=0    21.6s
PASS  aerial_heavy_dive_smoke    exit=0    script_errors=0    11.5s
PASS  aerial_route_20_smoke      exit=0    script_errors=0    20.4s
PASS  aerial_smoke               exit=0    script_errors=0    13.2s
PASS  anim_polish_smoke          exit=0    script_errors=0    11.5s
PASS  anim_smoke                 exit=0    script_errors=0     4.1s
PASS  arena_bounds_smoke         exit=0    script_errors=0    12.3s
PASS  arena_integration_smoke    exit=0    script_errors=0     8.6s
PASS  arena_look_smoke           exit=0    script_errors=0     0.6s
PASS  arena_roster_smoke         exit=0    script_errors=0     3.7s
PASS  armor_kit_smoke            exit=0    script_errors=0     0.8s
PASS  armor_readability_smoke    exit=0    script_errors=0     5.4s
PASS  armory_smoke               exit=0    script_errors=0    10.4s
PASS  audio_smoke                exit=0    script_errors=0     7.3s
PASS  bow_grip_smoke             exit=0    script_errors=0    12.4s
PASS  bow_lock_smoke             exit=0    script_errors=0     6.9s
PASS  bow_pose_smoke             exit=0    script_errors=0    13.4s
PASS  bow_smoke                  exit=0    script_errors=0    10.2s
PASS  bow_teardown_smoke         exit=0    script_errors=0     6.5s
PASS  camera_wall_smoke          exit=0    script_errors=0     9.7s
PASS  camera_zoom_smoke          exit=0    script_errors=0     0.4s
PASS  campaign_varkhan_smoke     exit=0    script_errors=0     2.0s
PASS  caster_smoke               exit=0    script_errors=0     2.8s
PASS  causeway_fork_smoke        exit=0    script_errors=0    11.4s
PASS  chain_issen_smoke          exit=0    script_errors=0     1.7s
PASS  chain_issen_targeting_smoke exit=0    script_errors=0     1.8s
PASS  character_model_smoke      exit=0    script_errors=0     6.4s
PASS  character_smoke            exit=0    script_errors=0     6.7s
PASS  character_stats_smoke      exit=0    script_errors=0     1.8s
PASS  defense_timing_smoke       exit=0    script_errors=0    10.2s
PASS  deflect_owner_lifecycle_smoke exit=0    script_errors=0    69.3s
PASS  display_smoke              exit=0    script_errors=0     0.9s
PASS  editor_skill_tree_smoke    exit=0    script_errors=0     2.4s
PASS  elite_smoke                exit=0    script_errors=0     1.6s
PASS  encounter_smoke            exit=0    script_errors=0    26.3s
PASS  enemy_fx_smoke             exit=0    script_errors=0     2.0s
PASS  enemy_grunt_smoke          exit=0    script_errors=0    10.3s
PASS  enemy_model_smoke          exit=0    script_errors=0     1.9s
PASS  enemy_token_park_smoke     exit=0    script_errors=0     3.1s
PASS  enemy_wall_launch_smoke    exit=0    script_errors=0    18.4s
PASS  env_style_smoke            exit=0    script_errors=0     1.7s
PASS  feedback_smoke             exit=0    script_errors=0     1.3s
PASS  flow_sweep_smoke           exit=0    script_errors=0   124.8s
PASS  gauntlet_body_smoke        exit=0    script_errors=0     3.2s
PASS  gauntlet_chain_smoke       exit=0    script_errors=0     9.4s
PASS  gear_fit_smoke             exit=0    script_errors=0    12.2s
PASS  ground_buffer_window_smoke exit=0    script_errors=0     8.1s
PASS  ground_combo_recovery_smoke exit=0    script_errors=0     8.2s
PASS  ground_layout_smoke        exit=0    script_errors=0    69.6s
PASS  guard_idle_skip_smoke      exit=0    script_errors=0     1.7s
PASS  guard_pose_smoke           exit=0    script_errors=0     1.8s
PASS  hair_smoke                 exit=0    script_errors=0     2.2s
PASS  held_sword_ready_smoke     exit=0    script_errors=0     6.7s
PASS  hud_hints_smoke            exit=0    script_errors=0     1.1s
PASS  hud_pause_smoke            exit=0    script_errors=0    13.9s
PASS  hud_redraw_smoke           exit=0    script_errors=0     0.7s
PASS  input_chord_smoke          exit=0    script_errors=0     4.7s
PASS  input_conflict_smoke       exit=0    script_errors=0     1.3s
PASS  input_modifier_smoke       exit=0    script_errors=0     0.4s
PASS  intro_gate_smoke           exit=0    script_errors=0    22.6s
PASS  issen_real_smoke           exit=0    script_errors=0     8.1s
PASS  issen_simulation_clock_smoke exit=0    script_errors=0     7.2s
PASS  issen_smoke                exit=0    script_errors=0     4.1s
PASS  jump_smoke                 exit=0    script_errors=0     4.9s
PASS  kagari_r34_smoke           exit=0    script_errors=0     8.0s
PASS  kagari_vesper_lab_motion_smoke exit=0    script_errors=0     4.9s
PASS  kane_blade_native_hit_smoke exit=0    script_errors=0     5.9s
PASS  kane_blade_native_smoke    exit=0    script_errors=0     5.9s
PASS  kane_character_smoke       exit=0    script_errors=0     2.8s
PASS  kane_graphite_equipped_smoke exit=0    script_errors=0     3.2s
PASS  katana_finisher_visual_smoke exit=0    script_errors=0     6.1s
PASS  katana_ground_endings_smoke exit=0    script_errors=0    13.3s
PASS  lab_r34_motion_smoke       exit=0    script_errors=0     5.7s
PASS  lab_range_smoke            exit=0    script_errors=0    19.5s
PASS  lab_ranged_fit_smoke       exit=0    script_errors=0     9.7s
PASS  launcher_pose_smoke        exit=0    script_errors=0     7.2s
PASS  leg_drive_smoke            exit=0    script_errors=0     3.8s
PASS  light_combo_anim_smoke     exit=0    script_errors=0     6.7s
PASS  loading_screen_smoke       exit=0    script_errors=0     4.0s
PASS  loadout_smoke              exit=0    script_errors=0     3.4s
PASS  menu_hero_smoke            exit=0    script_errors=0     5.9s
PASS  moon_mounts_smoke          exit=0    script_errors=0     4.9s
PASS  move_blocked_smoke         exit=0    script_errors=0     3.6s
PASS  options_smoke              exit=0    script_errors=0     9.8s
PASS  orphan_leak_smoke          exit=0    script_errors=0     1.6s
PASS  p5_precision_balance_smoke exit=0    script_errors=0    49.5s
PASS  pad_pause_smoke            exit=0    script_errors=0     5.5s
PASS  pause_input_regression_smoke exit=0    script_errors=0     3.7s
PASS  perf_enemy_pool_smoke      exit=0    script_errors=0     9.8s
PASS  player_mechanics_smoke     exit=0    script_errors=0     3.1s
PASS  player_weapons_smoke       exit=0    script_errors=0     1.7s
PASS  playtest_auto_log_smoke    exit=0    script_errors=0    13.1s
PASS  playtest_ux_flow_smoke     exit=0    script_errors=0     7.8s
PASS  readability_smoke          exit=0    script_errors=0     2.8s
PASS  run_end_smoke              exit=0    script_errors=0     4.0s
PASS  run_records_smoke          exit=0    script_errors=0     2.3s
PASS  select_lazy_preview_smoke  exit=0    script_errors=0     3.5s
PASS  shell_smoke                exit=0    script_errors=0    10.1s
PASS  show_fps_smoke             exit=0    script_errors=0     9.1s
PASS  skill_tree_economy_smoke   exit=0    script_errors=0    15.7s
PASS  skill_tree_edge_smoke      exit=0    script_errors=0    97.0s
PASS  skill_tree_pyre_smoke      exit=0    script_errors=0     1.4s
PASS  skill_tree_smoke           exit=0    script_errors=0     6.6s
PASS  skill_tree_ui_smoke        exit=0    script_errors=0     6.4s
PASS  skill_tree_vigil_smoke     exit=0    script_errors=0     1.9s
PASS  skill_tree_vow_smoke       exit=0    script_errors=0     7.6s
PASS  skin_smoke                 exit=0    script_errors=0     8.7s
PASS  souls_smoke                exit=0    script_errors=0     0.8s
PASS  stats_smoke                exit=0    script_errors=0     1.5s
PASS  status_effects_smoke       exit=0    script_errors=0     2.8s
PASS  status_process_gate_smoke  exit=0    script_errors=0     3.7s
PASS  style_smoke                exit=0    script_errors=0     0.5s
PASS  sword_grip_motion_smoke    exit=0    script_errors=0     3.5s
PASS  target_lock_smoke          exit=0    script_errors=0     9.9s
PASS  trail_order_smoke          exit=0    script_errors=0     7.2s
PASS  tutorial_elite_layout_smoke exit=0    script_errors=0     2.3s
PASS  tutorial_exit_smoke        exit=0    script_errors=0    14.8s
PASS  tutorial_smoke             exit=0    script_errors=0     8.5s
PASS  user_config_isolation_smoke exit=0    script_errors=0     2.1s
PASS  veyr_campaign_smoke        exit=0    script_errors=0    24.9s
PASS  veyr_ground_smoke          exit=0    script_errors=0     0.9s
PASS  veyr_logic_combat_smoke    exit=0    script_errors=0     1.9s
PASS  veyr_logic_routes_smoke    exit=0    script_errors=0     0.9s
PASS  veyr_logic_save_smoke      exit=0    script_errors=0     0.8s
PASS  veyr_motion_smoke          exit=0    script_errors=0    13.1s
PASS  veyr_orders_direct_smoke   exit=0    script_errors=0    23.4s
PASS  veyr_orders_vault_smoke    exit=0    script_errors=0    21.8s
PASS  veyr_retry_smoke           exit=0    script_errors=0    18.1s
PASS  veyr_terrain_smoke         exit=0    script_errors=0     6.6s
PASS  visual_smoke               exit=0    script_errors=0     0.5s
PASS  weapon_containment_smoke   exit=0    script_errors=0     2.5s
PASS  weapon_content_smoke       exit=0    script_errors=0     3.1s
PASS  weapon_motion_smoke        exit=0    script_errors=0    10.5s
PASS  weapon_smoke               exit=0    script_errors=0     1.6s
PASS  weapon_switch_smoke        exit=0    script_errors=0     1.6s
PASS  weapon_visual_smoke        exit=0    script_errors=0     6.2s
PASS  wind_trail_smoke           exit=0    script_errors=0     2.6s
```
</details>
