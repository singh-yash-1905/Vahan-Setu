import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vahan_setu/core/repository/doc_repo/document_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'document_event.dart';
import 'document_state.dart';

class DocumentBloc extends Bloc<DocumentEvent, DocumentState> {
  final DocumentRepository _repository;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  DocumentBloc(this._repository) : super(DocumentInitial()) {
    on<FetchExpiringDocuments>((event, emit) async {
      emit(DocumentLoading());

      try {
        final documents = await _repository.getExpiringSoonDocuments(
          days: event.days,
        );

        emit(DocumentsLoaded(documents));
      } catch (e) {
        emit(DocumentError(e.toString()));
      }
    });

    on<FetchExpiredDocuments>((event, emit) async {
      emit(DocumentLoading());

      try {
        final documents = await _repository.getExpiredDocuments();

        emit(DocumentsLoaded(documents));
      } catch (e) {
        emit(DocumentError(e.toString()));
      }
    });

    on<FetchReuploadRequests>((event, emit) async {
      emit(DocumentLoading());

      try {
        final documents = await _repository.getReuploadRequests();

        emit(DocumentsLoaded(documents));
      } catch (e) {
        emit(DocumentError(e.toString()));
      }
    });

    on<AllowReuploadEvent>((event, emit) async {
      try {
        await _repository.allowReupload(event.documentId);

        emit(DocumentActionSuccess('Reupload request approved successfully'));

        // Automatically refresh the list
        add(FetchReuploadRequests());
      } catch (e) {
        emit(DocumentError(e.toString()));
      }
    });

    on<RejectReuploadEvent>((event, emit) async {
      try {
        await _repository.rejectReupload(event.documentId);

        emit(DocumentActionSuccess('Reupload request rejected successfully'));

        // Automatically refresh the list
        add(FetchReuploadRequests());
      } catch (e) {
        emit(DocumentError(e.toString()));
      }
    });
    on<OpenDocumentFileEvent>((event, emit) async {
      // 1. Cache the current state (the list of documents) so we don't lose it
      final currentState = state;

      try {
        final token = await _storage.read(key: 'auth_token');

        if (token == null || token.isEmpty) {
          throw Exception('Authentication token missing. Please log in again.');
        }

        final url = await _repository.getDocumentFile(
          event.filename,
          token: token,
        );

        // 2. Emit the success state so the UI listener catches it
        emit(DocumentFileReady(url));

        // 3. Immediately restore the documents list to the screen
        if (currentState is DocumentsLoaded) {
          emit(currentState);
        }
      } catch (e) {
        // 2. Emit the error so the UI listener can show the SnackBar
        emit(DocumentError(e.toString().replaceAll('Exception: ', '')));

        // 3. Restore the documents list so the screen doesn't get stuck on Initializing
        if (currentState is DocumentsLoaded) {
          emit(currentState);
        }
      }
    });
  }
}
