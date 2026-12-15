import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// A looping Lottie animation driven by our own [AnimationController], so the
/// app (not the Lottie widget) owns play/pause state.
class LottieCard extends StatefulWidget {
  const LottieCard({super.key});

  static const String asset = 'assets/lottie/pulse.json';

  @override
  State<LottieCard> createState() => _LottieCardState();
}

class _LottieCardState extends State<LottieCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _playing = false;

  void _onLoaded(LottieComposition composition) {
    _controller.duration = composition.duration;
    _setPlaying(true);
  }

  void _setPlaying(bool play) {
    // Guard: the controller has no duration until the composition loads.
    if (_controller.duration == null) return;
    if (play) {
      _controller.repeat();
    } else {
      _controller.stop();
    }
    setState(() => _playing = play);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Lottie animation',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Lottie.asset(
              LottieCard.asset,
              controller: _controller,
              onLoaded: _onLoaded,
              height: 160,
              errorBuilder: (context, error, stack) =>
                  const SizedBox(height: 160, child: Center(child: Text('Animation failed to load'))),
            ),
            TextButton.icon(
              onPressed: () => _setPlaying(!_playing),
              icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
              label: Text(_playing ? 'Pause' : 'Play'),
            ),
          ],
        ),
      ),
    );
  }
}
