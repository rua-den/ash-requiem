# ASH REQUIEM · 0.8.5

[PR #101](https://github.com/rua-den/ash-requiem/pull/101) · [Kiểm tra combat và ảnh Arena](https://github.com/rua-den/ash-requiem/actions/runs/51884120928) · [Chụp lại boss](https://github.com/rua-den/ash-requiem/actions/runs/51885167779) · [CI cuối](https://github.com/rua-den/ash-requiem/actions/runs/51885257291)

Ảnh PNG gốc từ Godot 4.8, Linux, OpenGL dựng bằng phần mềm, 1280 × 720, 60 bước/giây, zoom 16.5, Normal, tắt rung. Các cảnh được dàn dựng trong game để lặp đúng thời điểm. Thông số này không đo FPS trên GPU thật.

## Kagari · cùng khung hình khi quét roi

Trước khi sửa, máy dựng chậm làm vệt roi mất trước khi có mẫu thứ hai. Ảnh sau dùng đồng hồ chuyển động của Kagari. Nhìn sát đầu roi phía dưới mép đỏ. Đường vàng mảnh đánh dấu chuyển động, vùng đỏ báo phạm vi đòn.

| Trước | Sau |
|---|---|
| ![Trước](05_before.png) | ![Sau](05_kagari_whip.png) |

## Ba trận boss

Ảnh từ bản d5cd6dd9. Cảnh Kagari dùng sân kiểm thử với camera gameplay. Varkhan và Morthis dùng bản đồ chiến dịch.

| Boss | Báo đòn | Khi ra đòn |
|---|---|---|
| Varkhan | ![Báo đập](01_varkhan_tell.png) | ![Đập kiếm](02_varkhan_impact.png) |
| Kagari | ![Báo quét](04_kagari_tell.png) | ![Quét roi](05_kagari_whip.png) |
| Morthis | ![Vùng chuông](07_morthis_tell.png) | ![Gợn sau tiếng chuông](08_morthis_ripple.png) |

### Morthis · dây đứt

Công cụ chụp áp sát thương 999 để quan sát dây co lại. Con số này chỉ dùng để dựng cảnh.

![Dây đứt](10_morthis_thread_cut.png)

## Combat Lab · Vesper

Ảnh Arena từ bản 4032098a trước khi chỉnh đồng hồ riêng cho roi boss. Mở ảnh gốc để nhìn bụi và vết nứt trên nền đá.

| Heavy | Slam |
|---|---|
| ![Heavy](heavy.png) | ![Slam](slam.png) |

| True Issen | Perfect Guard |
|---|---|
| ![True Issen](issen.png) | ![Perfect Guard](guard.png) |

## Kết quả kiểm tra

- Low và High trùng 20 trường kết quả ở 8 cặp chạy cùng seed, gồm 4 vũ khí × 2 cách đánh. Lặp đòn với roi và cung thua ở cả hai mức.
- Chạy Vesper đổi đòn trên 35fa97d6 và bản trước sửa roi boss cho cùng kết quả sau 9.122 tick, hạ 40 địch.
- Mỗi mức hiệu ứng chạy 3.600 frame mô phỏng. Sáu slot cùng hoạt động và không tăng số node. P95 riêng phần cập nhật CPU của hiệu ứng chạm đất lần lượt là 84, 124 và 157 µs trên runner.
- Combat Lab chạy 62 giây thực, 6 lần khởi động lại, 1 lần quay về menu. Bốn lượt Morthis và ba tình huống Garden qua kiểm tra.
- Còn cần xác minh trên Windows và GPU thật, kiểm tra tay cầm và nghe bản phối.
