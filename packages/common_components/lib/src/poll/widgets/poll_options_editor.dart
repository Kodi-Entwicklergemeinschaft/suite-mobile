import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:theme/theme.dart';

/// Editable list of poll options for a poll-type listing — one text field
/// per option (up to [maxOptions]), each individually removable, plus a
/// trailing "add option" action that hides once the cap is reached.
///
/// Seeded once from [initialOptions] — e.g. the options resolved from
/// `GET /api/listings/{id}` when editing an existing poll — and never
/// re-seeded afterwards; the caller owns the authoritative list via
/// [onChanged], which fires with the full current list (in order) on every
/// add/remove/edit. Preserving each [PollOptionModel.id] through edits is
/// what lets the update payload distinguish a renamed existing option
/// (`{id, title}`) from a brand new one (`{title}`) — see
/// [PollOptionModel.toJson].
///
/// State is owned by a widget-scoped Riverpod [Notifier] rather than
/// [State.setState] — the nested [ProviderScope] gives each instance its
/// own container, seeded once from [initialOptions] and torn down with the
/// widget, so multiple editors on screen never share state.
class PollOptionsEditor extends StatelessWidget {
  final List<PollOptionModel> initialOptions;
  final ValueChanged<List<PollOptionModel>> onChanged;
  final int maxOptions;
  final String? optionHintText;
  final String? addOptionLabel;
  final Color? borderColor;
  final double? borderWidth;
  final double borderRadius;
  final Color? hintTextColor;
  final double? hintFontSize;
  final FontWeight? hintFontWeight;
  final EdgeInsets? contentPadding;

  const PollOptionsEditor({
    super.key,
    required this.initialOptions,
    required this.onChanged,
    this.maxOptions = 10,
    this.optionHintText,
    this.addOptionLabel,
    this.borderColor,
    this.borderWidth,
    this.borderRadius = 8,
    this.hintTextColor,
    this.hintFontSize,
    this.hintFontWeight,
    this.contentPadding,
  });

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        _pollOptionsProvider.overrideWith(
          () => _PollOptionsNotifier(initialOptions),
        ),
      ],
      child: _PollOptionsEditorView(
        onChanged: onChanged,
        maxOptions: maxOptions,
        optionHintText: optionHintText,
        addOptionLabel: addOptionLabel,
        borderColor: borderColor,
        borderWidth: borderWidth,
        borderRadius: borderRadius,
        hintTextColor: hintTextColor,
        hintFontSize: hintFontSize,
        hintFontWeight: hintFontWeight,
        contentPadding: contentPadding,
      ),
    );
  }
}

class _PollOptionsNotifier extends Notifier<List<PollOptionModel>> {
  _PollOptionsNotifier(this._seed);

  final List<PollOptionModel> _seed;

  @override
  List<PollOptionModel> build() => List.of(_seed);

  void add(int maxOptions) {
    if (state.length >= maxOptions) return;
    state = [...state, const PollOptionModel(title: '')];
  }

  void removeAt(int index) {
    state = [...state]..removeAt(index);
  }

  void updateTitleAt(int index, String title) {
    final updated = [...state];
    updated[index] = updated[index].copyWith(title: title);
    state = updated;
  }
}

/// Deliberately un-buildable outside a [PollOptionsEditor] — every instance
/// overrides this via a nested [ProviderScope] seeded with its own
/// [initialOptions], so the provider is never read from the default
/// (unscoped) container.
final _pollOptionsProvider =
    NotifierProvider.autoDispose<_PollOptionsNotifier, List<PollOptionModel>>(
  () => throw StateError(
    '_pollOptionsProvider must be overridden by PollOptionsEditor',
  ),
);

class _PollOptionsEditorView extends ConsumerStatefulWidget {
  final ValueChanged<List<PollOptionModel>> onChanged;
  final int maxOptions;
  final String? optionHintText;
  final String? addOptionLabel;
  final Color? borderColor;
  final double? borderWidth;
  final double borderRadius;
  final Color? hintTextColor;
  final double? hintFontSize;
  final FontWeight? hintFontWeight;
  final EdgeInsets? contentPadding;

  const _PollOptionsEditorView({
    required this.onChanged,
    required this.maxOptions,
    this.optionHintText,
    this.addOptionLabel,
    this.borderColor,
    this.borderWidth,
    required this.borderRadius,
    this.hintTextColor,
    this.hintFontSize,
    this.hintFontWeight,
    this.contentPadding,
  });

  @override
  ConsumerState<_PollOptionsEditorView> createState() =>
      _PollOptionsEditorViewState();
}

class _PollOptionsEditorViewState
    extends ConsumerState<_PollOptionsEditorView> {
  final List<TextEditingController> _controllers = [];

  @override
  void initState() {
    super.initState();
    final options = ref.read(_pollOptionsProvider);
    _controllers.addAll([
      for (final option in options) TextEditingController(text: option.title),
    ]);
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    if (ref.read(_pollOptionsProvider).length >= widget.maxOptions) return;
    _controllers.add(TextEditingController());
    ref.read(_pollOptionsProvider.notifier).add(widget.maxOptions);
  }

  void _removeAt(int index) {
    final removedController = _controllers.removeAt(index);
    ref.read(_pollOptionsProvider.notifier).removeAt(index);
    removedController.dispose();
  }

  void _updateTitleAt(int index, String title) {
    ref.read(_pollOptionsProvider.notifier).updateTitleAt(index, title);
  }

  @override
  Widget build(BuildContext context) {
    // Mirrors the old `_notify()` call at the end of every mutator — fires
    // whenever the notifier's state actually changes, so the caller always
    // sees the full current list without each handler notifying by hand.
    ref.listen<List<PollOptionModel>>(_pollOptionsProvider, (previous, next) {
      widget.onChanged(List.unmodifiable(next));
    });

    final options = ref.watch(_pollOptionsProvider);
    final canAddMore = options.length < widget.maxOptions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < options.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: CommonTextField(
                    controller: _controllers[i],
                    hintText: widget.optionHintText,
                    showClearButton: false,
                    borderColor: widget.borderColor,
                    borderWidth: widget.borderWidth,
                    borderRadius: widget.borderRadius,
                    hintFontSize: widget.hintFontSize,
                    hintTextColor: widget.hintTextColor,
                    hintFontWeight: widget.hintFontWeight,
                    contentPadding: widget.contentPadding,
                    onChanged: (value) => _updateTitleAt(i, value),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: () => _removeAt(i),
                ),
              ],
            ),
          ),
        if (canAddMore)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              widget.addOptionLabel ?? 'Add option',
              type: ButtonType.outline,
              // Outline buttons take their border/label from
              // `backgroundColor`; null keeps the default `primary`.
              backgroundColor: context.featureColors.outlineButton,
              icon: Icon(
                Icons.add,
                size: 18.sp,
                color: context.featureColors.outlineButton,
              ),
              onPressed: _addOption,
            ),
          ),
      ],
    );
  }
}
