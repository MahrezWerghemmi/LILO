import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../models.dart';
import '../models/study_task.dart';
import '../models/user.dart';
import '../models/social_models.dart';

final studyStatisticsProvider = FutureProvider<Stats>((ref) async {
  final api = await ApiClient.fromStoredSession();
  if (api.token == null) {
    throw const ApiException(401, 'Sign in to view your study data.');
  }
  return api.stats();
});

final roomsProvider = FutureProvider<List<Room>>((ref) async {
  final api = await ApiClient.fromStoredSession();
  if (api.token == null) {
    throw const ApiException(401, 'Sign in to view study rooms.');
  }
  return api.rooms();
});

final tasksProvider = FutureProvider<List<StudyTask>>((ref) async {
  final api = await ApiClient.fromStoredSession();
  if (api.token == null) {
    throw const ApiException(401, 'Sign in to view your planner.');
  }
  return api.tasks();
});

final challengesProvider = FutureProvider<List<Challenge>>((ref) async {
  final api = await ApiClient.fromStoredSession();
  if (api.token == null) {
    throw const ApiException(401, 'Sign in to view study challenges.');
  }
  return api.challenges();
});

final profileProvider = FutureProvider<User>((ref) async {
  final api = await ApiClient.fromStoredSession();
  if (api.token == null) {
    throw const ApiException(401, 'Sign in to view your profile.');
  }
  return api.profile();
});

final roomDetailsProvider =
    FutureProvider.family<RoomDetails, String>((ref, roomId) async {
  final api = await ApiClient.fromStoredSession();
  if (api.token == null) {
    throw const ApiException(401, 'Sign in to enter a study room.');
  }
  return api.roomDetails(roomId);
});

final challengeDetailsProvider =
    FutureProvider.family<ChallengeDetails, String>((ref, challengeId) async {
  final api = await ApiClient.fromStoredSession();
  if (api.token == null) {
    throw const ApiException(401, 'Sign in to view this challenge.');
  }
  return api.challengeDetails(challengeId);
});

final globalRankingsProvider =
    FutureProvider.family<RankingPage, String>((ref, period) async {
  final api = await ApiClient.fromStoredSession();
  if (api.token == null) {
    throw const ApiException(401, 'Sign in to view rankings.');
  }
  return api.rankings(period: period);
});

final friendsRankingsProvider =
    FutureProvider.family<RankingPage, String>((ref, period) async {
  final api = await ApiClient.fromStoredSession();
  if (api.token == null) {
    throw const ApiException(401, 'Sign in to view friend rankings.');
  }
  return api.rankings(period: period, friendsOnly: true);
});
