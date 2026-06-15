import 'package:flutter/foundation.dart';

enum ViewState { idle, loading, error, empty }

@immutable
class ViewData<T> {
  final T? data;
  final ViewState state;
  final String? error;

  const ViewData._({this.data, required this.state, this.error});

  factory ViewData.loading() => const ViewData._(state: ViewState.loading);
  factory ViewData.error(String error) => ViewData._(state: ViewState.error, error: error);
  factory ViewData.data(T data) => ViewData._(state: ViewState.idle, data: data);
  factory ViewData.empty() => const ViewData._(state: ViewState.empty);

  bool get isLoading => state == ViewState.loading;
  bool get isError => state == ViewState.error;
  bool get isEmpty_ => state == ViewState.empty;
  bool get hasData => state == ViewState.idle && data != null;
}
