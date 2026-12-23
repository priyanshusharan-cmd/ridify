import 'package:flutter/material.dart';
import 'dart:async';
import '../services/place_search_service.dart';

class AddressSearchWidget extends StatefulWidget {
  final String hintText;
  final IconData prefixIcon;
  final Color iconColor;
  final Function(String name, double lat, double lon) onSelected;
  final TextEditingController controller;
  final VoidCallback? onMapTap;
  /// The user typed something else, so the last selected place no longer applies.
  final VoidCallback? onEdited;

  const AddressSearchWidget({
    super.key,
    required this.hintText,
    required this.prefixIcon,
    required this.iconColor,
    required this.onSelected,
    required this.controller,
    this.onMapTap,
    this.onEdited,
  });

  @override
  State<AddressSearchWidget> createState() => _AddressSearchWidgetState();
}

class _AddressSearchWidgetState extends State<AddressSearchWidget> {
  Timer? _debounce;
  List<Map<String, dynamic>> _suggestions = [];
  bool _isLoading = false;
  bool _searchFailed = false;
  // Ignores responses to older queries that arrive after newer ones
  int _searchId = 0;
  OverlayEntry? _overlayEntry;
  final LayerLink _layerLink = LayerLink();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        if (_suggestions.isNotEmpty || _searchFailed) {
          _showOverlay();
        }
      } else {
        // Small delay to allow tap on overlay items to register before removing
        Future.delayed(const Duration(milliseconds: 150), () {
          if (mounted && !_focusNode.hasFocus) {
            _removeOverlay();
          }
        });
      }
    });
  }

  Future<void> _searchAddress(String query) async {
    if (!mounted) return;
    final searchId = ++_searchId;
    if (query.isEmpty) {
      setState(() {
        _suggestions = [];
        _searchFailed = false;
        _isLoading = false;
      });
      _removeOverlay();
      return;
    }

    setState(() => _isLoading = true);

    List<Map<String, dynamic>> suggestions = [];
    bool failed = false;
    try {
      suggestions = await PlaceSearchService.searchAddress(query);
    } catch (e) {
      debugPrint("Search error: $e");
      failed = true;
    }
    if (!mounted || searchId != _searchId) return;
    setState(() {
      _suggestions = suggestions;
      _searchFailed = failed;
      _isLoading = false;
    });
    if ((_suggestions.isNotEmpty || _searchFailed) && _focusNode.hasFocus) {
      _showOverlay();
    } else {
      _removeOverlay();
    }
  }

  void _onChanged(String value) {
    widget.onEdited?.call();
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      _searchAddress(value);
    });
  }

  void _showOverlay() {
    if (!mounted) return;
    if (_overlayEntry != null) {
      _overlayEntry!.markNeedsBuild();
      return;
    }

    RenderBox renderBox = context.findRenderObject() as RenderBox;
    var size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: size.width,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: Offset(0.0, size.height + 5.0),
          child: Material(
            elevation: 4.0,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              constraints: const BoxConstraints(maxHeight: 200),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
              child: _searchFailed
                  ? Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        widget.onMapTap != null
                            ? "Search is unavailable right now. Try again, or pick the spot on the map."
                            : "Search is unavailable right now. Please try again.",
                        style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.bodyMedium?.color),
                      ),
                    )
                  : ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: _suggestions.length,
                itemBuilder: (context, index) {
                  final item = _suggestions[index];
                  return ListTile(
                    title: Text(
                      item['title'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                      ),
                    ),
                    subtitle: (item['subtitle'] as String).isEmpty
                        ? null
                        : Text(
                            item['subtitle'],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
                            ),
                          ),
                    onTap: () {
                      PlaceSearchService.setBias(item['lat'], item['lon']);
                      widget.controller.text = item['display_name'];
                      widget.onSelected(
                        item['display_name'],
                        item['lat'],
                        item['lon'],
                      );
                      setState(() {
                        _suggestions = [];
                      });
                      _removeOverlay();
                      FocusScope.of(context).unfocus();
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _debounce = null;
    _focusNode.dispose();
    _removeOverlay();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: TextField(
        controller: widget.controller,
        focusNode: _focusNode,
        onChanged: _onChanged,
        textAlignVertical: TextAlignVertical.center,
        style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
          prefixIcon: Icon(widget.prefixIcon, color: widget.iconColor),
          hintText: widget.hintText,
          hintStyle: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.5)),
          border: InputBorder.none,
          suffixIcon: _isLoading
              ? const Padding(
                  padding: EdgeInsets.all(12.0),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : widget.onMapTap != null
                  ? IconButton(
                      icon: Icon(Icons.map_outlined, color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.6)),
                      onPressed: widget.onMapTap,
                    )
                  : null,
        ),
      ),
    );
  }
}
