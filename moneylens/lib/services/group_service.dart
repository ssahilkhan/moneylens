import 'api_service.dart';
import '../models/family_member.dart';
import '../models/family_group.dart';

class GroupService {
  final ApiService _api = ApiService();

  Future<List<FamilyMember>> getMembers() async {
    final res = await _api.get('/family/members');
    final list = res['members'] as List? ?? [];
    return list.map((e) => FamilyMember.fromJson(e)).toList();
  }

  Future<FamilyMember> addMember(FamilyMember member) async {
    final res = await _api.post('/family/members', member.toJson());
    return FamilyMember.fromJson(res['member'] ?? res);
  }

  Future<FamilyMember> updateMember(FamilyMember member) async {
    final res = await _api.put('/family/members/${member.id}', member.toJson());
    return FamilyMember.fromJson(res['member'] ?? res);
  }

  Future<void> deleteMember(String id) async {
    await _api.delete('/family/members/$id');
  }

  Future<List<FamilyGroup>> getGroups() async {
    final res = await _api.get('/family/groups');
    final list = res['groups'] as List? ?? [];
    return list.map((e) => FamilyGroup.fromJson(e)).toList();
  }

  Future<FamilyGroup> createGroup(Map<String, dynamic> body) async {
    final res = await _api.post('/family/groups', body);
    return FamilyGroup.fromJson(res['group'] ?? res);
  }

  Future<void> deleteGroup(String id) async {
    await _api.delete('/family/groups/$id');
  }
}
