import 'dart:async';

import 'package:flutter/material.dart';
import 'package:light_novel_reader_client/utils/design_tokens.dart';
import 'package:light_novel_reader_client/utils/spacing.dart';
import 'package:light_novel_reader_client/utils/text_styles.dart';

/// A modern search bar component with smooth animations and clean design.
///
/// Supports inline expansion, debounced input, and customizable trailing widgets.
class CustomSearchBar extends StatefulWidget {
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;
  final List<Widget>? trailing;
  final String hintText;
  final String initialValue;
  final Duration debounceDuration;

  const CustomSearchBar({
    super.key,
    required this.onChanged,
    this.onClear,
    this.trailing,
    this.hintText = 'Search',
    this.initialValue = '',
    this.debounceDuration = const Duration(milliseconds: 300),
  });

  @override
  State<CustomSearchBar> createState() => _CustomSearchBarState();
}

class _CustomSearchBarState extends State<CustomSearchBar> with SingleTickerProviderStateMixin {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  late AnimationController _animationController;
  late Animation<double> _widthAnimation;

  bool _isExpanded = false;
  Timer? _debounceTimer;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _animationController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
    _focusNode = FocusNode();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );

    _widthAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutCubic,
    );

    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus && _isExpanded) {
      // Don't close immediately, give time for tap events
      Future.delayed(const Duration(milliseconds: 200), () {
        if (!mounted) return;
        if (!_focusNode.hasFocus && _controller.text.isEmpty) {
          _collapse();
        }
      });
    }
  }

  void _expand() {
    setState(() => _isExpanded = true);
    _animationController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  void _collapse() {
    setState(() => _isExpanded = false);
    _animationController.reverse();
    _controller.clear();
    widget.onChanged('');
    widget.onClear?.call();
  }

  void _onTextChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(widget.debounceDuration, () {
      if (mounted) {
        widget.onChanged(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isExpanded) {
      return AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Transform.scale(
            scale: 1.0,
            child: IconButton(
              icon: Icon(Icons.search, size: 20),
              onPressed: _expand,
              tooltip: 'Search',
              style: IconButton.styleFrom(
                padding: const EdgeInsets.all(Spacing.sm),
              ),
            ),
          );
        },
      );
    }

    return FadeTransition(
      opacity: _widthAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.1, 0),
          end: Offset.zero,
        ).animate(_widthAnimation),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
            border: Border.all(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            onChanged: _onTextChanged,
            autofocus: true,
            style: TextStyles.bodyMedium(context),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: TextStyles.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
              prefixIcon: Padding(
                padding: const EdgeInsets.only(left: Spacing.md, right: Spacing.sm),
                child: Icon(
                  Icons.search,
                  size: 20,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.trailing != null) ...widget.trailing!,
                  Tooltip(
                    message: _controller.text.isNotEmpty ? 'Clear' : 'Close',
                    child: InkWell(
                      onTap: () {
                        if (_controller.text.isNotEmpty) {
                          _controller.clear();
                          _onTextChanged('');
                          widget.onClear?.call();
                        } else {
                          _collapse();
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Spacing.xs, vertical: Spacing.sm),
                        child: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              border: InputBorder.none,
              filled: false,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: Spacing.md,
                vertical: Spacing.md,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
