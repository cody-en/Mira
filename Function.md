
- Tính năng Điều hướng Chuyên nghiệp:
   • Nút "Bắt đầu điều hướng": Xuất hiện ngay trên bản đồ khi Mira đã tìm thấy một lộ trình khả thi. Khi nhấn, bản đồ sẽ tự động zoom và tập trung vào vị trí xe của bạn để bắt đầu hành trình.
   • Nút "Preview điều hướng": Cho phép bạn mở một danh sách xem trước toàn bộ các bước (steps) của hành trình trong một danh sách cuộn mượt mà. Bạn có thể khảo sát trước từng ngã rẽ và tên đường sắp đi để chuẩn bị tốt nhất.
   • Tự động ẩn/hiện: Cả hai nút này sẽ chỉ xuất hiện khi có dữ liệu điều hướng khả dụng, giúp bản đồ luôn thoáng đãng nhất khi bạn không dùng dẫn đường.

- Tối ưu hóa UI & Bố trí Nút:
   • Nhật ký hành trình: Đã được chuyển sang phần Bản đồ (trái), nằm phía trên nút Recenter ở góc dưới trái để thuận tiện theo dõi khi đang xem Map.
   • Nhật ký trò chuyện: Di chuyển vào vị trí ổn định trong vùng Dashboard (phải) để đảm bảo nút luôn hoạt động tốt và không bị che khuất.

- Sửa lỗi La bàn (Compass Error) & Animation mượt mà:
   • Icon xe mượt mà: Icon xe hiện tại sử dụng dữ liệu la bàn từ thiết bị (FlutterCompass) kết hợp với GPS. Icon sẽ tự động xoay theo thời gian thực cực kỳ nhạy bén, giúp việc quan sát trên bản đồ mượt mà hơn.

- Tự động bám đuổi & Xoay bản đồ (Up-Ahead Mode):
   • Khi bạn bắt đầu đi theo dẫn đường (isNavigating), Mira sẽ tự động xoay bản đồ sao cho hướng xe chạy luôn luôn hướng lên phía trên màn hình.
   • Adaptive Zoom: Mira tự động thu nhỏ bản đồ khi đi đường trường (>1km) và phóng to khi sắp tới ngã rẽ (<1km).

- Thông báo điều hướng Top Floating & Căn giữa Dashboard:
   • Top Notification: Một thẻ thông báo nổi ("Dynamic Island" style) sẽ xuất hiện ở trên cùng bản đồ để hiển thị hướng dẫn rẽ và khoảng cách.
   • Thanh chia linh hoạt: Bạn có thể vuốt đường ranh giới dọc để đổi tỉ lệ Map (tối đa 5:5).
   • Căn giữa tuyệt đối: Toàn bộ widget bên Dashboard (Phải) hiện tại luôn nằm chính giữa khung nhìn.

- Thanh chia màn hình linh hoạt (Draggable Divider):
   • Thêm một đường ranh giới dọc giữa Bản đồ và Dashboard. Bạn có thể vuốt (drag) đường này qua lại để thay đổi tỉ lệ hiển thị.
   • Bản đồ có thể mở rộng tối đa lên đến 50% (tỉ lệ 5:5) so với toàn màn hình, giúp bạn linh hoạt ưu tiên giữa việc quan sát bản đồ hoặc tương tác với trợ lý.

- Căn giữa tuyệt đối Dashboard:
   • Tôi đã sử dụng LayoutBuilder kết hợp với ConstrainedBox và MainAxisAlignment.center.
   • Giờ đây, toàn bộ các widget như: Số KM/H, biểu cảm Mira, và nút Micro sẽ luôn nằm chính giữa tuyệt đối của vùng Dashboard bên phải, bất kể bạn có kéo dãn tỉ lệ màn hình như thế nào.

- Thông báo điều hướng Top Floating (Dynamic Island style):
   • Thẻ chỉ dẫn rẽ được thiết kế lại sang trọng hơn, hiển thị các Icon biển báo sinh động (Rẽ trái, phải, đi thẳng, vòng xuyến...).
   • Nội dung được đồng bộ hoàn toàn với giọng nói của trợ lý, giúp bạn nhận diện hướng đi chỉ trong tích tắc.

- Bản đồ phong cách 3D (MapTiler Voyager):
   • Sử dụng bộ map hỗ trợ hiển thị khối 3D cho các tòa nhà và building (đổ bóng và phối cảnh), giúp không gian bản đồ trở nên cực kỳ sinh động và hiện đại.

- Mở rộng Nhật ký & Xem lại hành trình:
   • Chiều ngang của "Nhật ký hành trình" và "Nhật ký trò chuyện" đã được mở rộng để hiển thị thông tin rõ ràng hơn.
   • Tính năng Xem lại: Khi bạn chạm vào một hành trình cũ trong Nhật ký, Mira sẽ tự động vẽ lại lộ trình đó lên bản đồ để bạn khảo sát.

** Chưa làm:
- Tôi muốn đổi sang dùng https://maplibre.org/ để thay thế cho map hiển thị trên bản đồ hiện tại.
3D Building: https://maplibre.org/maplibre-gl-js/docs/examples/display-buildings-in-3d
3D Terrain: https://maplibre.org/maplibre-gl-js/docs/examples/3d-terrain/