# Smooth Chase A/B (v62)

Free Drive defaults to **Chase: Stock**. Tap the new control next to Camera
to switch to **Chase: Smooth** and tap again to restore Stock (desktop: U).
The regular Camera control still switches to the cockpit and back to your
chosen chase camera. The automatic block benchmark stays on Stock.

Both chase cameras use the same framing, field of view, clipping distances,
cull mask and raw target transform. Stock stays attached to the craft. Smooth
follows two world-space samples of that same camera pose and interpolates
between them each rendered frame, using the engine's physics fraction.
The motion can lag the latest physics pose by up to a physics tick; no extra
spring, steering assist or velocity change is applied. Switching or teleporting
resets the two samples. No global interpolation setting is changed.

Compare the same place, speed, look, shadow settings and steering gesture.
Try a tight circle at speed on clear ground rather than around traffic and
buildings. Wait a short moment after switching for the diagnostic samples.
If the view feels smoother with similar frame times, chase motion was a
factor. If slow frames or craft movement are still choppy, measure those
separately; this setting cannot fix GPU or streaming hitches, and does not
smooth the craft render independently of the view.

The headless check exercises the Free Drive touch buttons, a high-speed turn
with matching raw physics states across modes, in-between camera transforms,
cockpit selection, and a route reset. It does not measure Android frame rate
or certify perceived smoothness.
