import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../domain/report.dart';
import 'components.dart';

Future<Place> currentPlace() async {
  if (!await Geolocator.isLocationServiceEnabled())
    throw StateError('Location is off. Use a map pin or enter an address.');
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied)
    permission = await Geolocator.requestPermission();
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever)
    throw StateError(
      'Location permission is off. Choose a pin or enter an address.',
    );
  final p = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 15),
    ),
  );
  return Place('', p.latitude, p.longitude);
}

class IssueMap extends StatefulWidget {
  const IssueMap({
    super.key,
    this.reports = const [],
    this.pin,
    this.onPin,
    this.onReport,
    this.height = 290,
    this.locate = false,
  });
  final List<Report> reports;
  final Place? pin;
  final ValueChanged<Place>? onPin;
  final ValueChanged<Report>? onReport;
  final double height;
  final bool locate;
  @override
  State<IssueMap> createState() => _IssueMapState();
}

class _IssueMapState extends State<IssueMap> {
  final controller = MapController();
  bool locating = false;
  LatLng? me;
  @override
  void didUpdateWidget(IssueMap old) {
    super.didUpdateWidget(old);
    final pin = widget.pin;
    if (pin != null &&
        pin.pinned &&
        (old.pin?.lat != pin.lat || old.pin?.lng != pin.lng)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted)
          controller.move(LatLng(pin.lat!, pin.lng!), controller.camera.zoom);
      });
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pinned = widget.reports.where((r) => r.draft.place.pinned);
    final start = widget.pin?.pinned == true
        ? widget.pin
        : pinned.firstOrNull?.draft.place;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            FlutterMap(
              mapController: controller,
              options: MapOptions(
                initialCenter: LatLng(
                  start?.lat ?? 43.6532,
                  start?.lng ?? -79.4101,
                ),
                initialZoom: 14,
                onTap: widget.onPin == null
                    ? null
                    : (_, p) =>
                          widget.onPin!(Place('', p.latitude, p.longitude)),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'org.greenfix.greenfix',
                  maxNativeZoom: 19,
                ),
                MarkerLayer(
                  markers: [
                    if (me != null)
                      Marker(
                        point: me!,
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.blue,
                        ),
                      ),
                    for (final r in pinned)
                      Marker(
                        width: 48,
                        height: 48,
                        point: LatLng(r.draft.place.lat!, r.draft.place.lng!),
                        child: IconButton.filled(
                          tooltip: r.draft.title,
                          onPressed: () => widget.onReport?.call(r),
                          icon: Icon(categoryIcon(r.draft.category), size: 20),
                        ),
                      ),
                    if (widget.pin?.pinned == true)
                      Marker(
                        width: 48,
                        height: 48,
                        point: LatLng(widget.pin!.lat!, widget.pin!.lng!),
                        child: const Icon(
                          Icons.location_pin,
                          color: Color(0xffaa4533),
                          size: 42,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Material(
                color: Colors.white,
                child: InkWell(
                  onTap: () => launchUrl(
                    Uri.parse('https://www.openstreetmap.org/copyright'),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(5),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ),
                ),
              ),
            ),
            if (widget.locate)
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filledTonal(
                  tooltip: 'Find my location',
                  onPressed: locating
                      ? null
                      : () async {
                          setState(() => locating = true);
                          try {
                            final p = await currentPlace();
                            if (mounted) {
                              setState(() => me = LatLng(p.lat!, p.lng!));
                              controller.move(me!, 15);
                            }
                          } catch (e) {
                            if (context.mounted) message(context, e);
                          } finally {
                            if (mounted) setState(() => locating = false);
                          }
                        },
                  icon: const Icon(Icons.my_location),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
