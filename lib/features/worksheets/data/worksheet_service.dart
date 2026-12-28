import 'package:supabase_flutter/supabase_flutter.dart';
import '../../billing/domain/billing_models.dart';
import '../domain/worksheet_models.dart';

class WorksheetException implements Exception {
  const WorksheetException(this.message,{this.code});
  final String message;
  /// Código do servidor (ex.: DAILY_ASSIGNMENT_LIMIT_REACHED), quando existe.
  final String? code;
}
class WorksheetService {
  const WorksheetService(this.client,{required this.parentToken,required this.onParentLocked});
  final SupabaseClient client;
  final String? Function() parentToken;
  final void Function() onParentLocked;

  /// Com [schoolYear], só as disciplinas que têm fichas publicadas nesse ano.
  Future<List<SchoolSubject>> subjects({int? schoolYear}) async =>
      (await _list('/v1/subjects',{if(schoolYear!=null)'schoolYear':'$schoolYear'})).map(SchoolSubject.fromJson).toList();
  Future<List<SchoolTopic>> topics(String subjectId,int year) async =>
      (await _list('/v1/topics',{'subjectId':subjectId,'schoolYear':'$year'})).map(SchoolTopic.fromJson).toList();
  /// Com [childId], cada ficha traz quantas vezes essa criança já a fez.
  Future<List<WorksheetSummary>> proposals(String subjectId,int year,Set<String> topicIds,{String? childId}) async =>
      (await _list('/v1/worksheets',{'subjectId':subjectId,'schoolYear':'$year','topicIds':topicIds.join(','),if(childId!=null)'childId':childId})).map(WorksheetSummary.fromJson).toList();
  /// Plano e utilização de hoje da criança (vem na listagem das fichas atribuídas).
  Future<ChildDailyAccess?> childAccess(String childId) async =>
      ChildDailyAccess.tryParse((await _request('/v1/children/$childId/assignments'))['access']);
  Future<Map> detail(WorksheetSummary worksheet) => _request('/v1/worksheets/${worksheet.id}',query:{'versionId':worksheet.versionId});
  /// [writtenAnswerMode]: 'typed' (a criança escreve na app) ou 'paper' (resolve no caderno).
  Future<void> assign(String childId,String versionId,String requestId,{String writtenAnswerMode='typed'}) async {
    final result=await _request('/v1/children/$childId/assignments',method:HttpMethod.post,
      body:{'worksheetVersionId':versionId,'clientRequestId':requestId,'writtenAnswerMode':writtenAnswerMode});
    if(result['childId']!=childId || result['worksheetVersionId']!=versionId || result['status']!='active'
      || result['writtenAnswerMode']!=writtenAnswerMode) {
      throw const WorksheetException('Não foi possível confirmar a disponibilização da ficha. Tenta novamente.');
    }
  }
  /// Vaga do dia e máximo de perguntas das fichas criadas por IA para a criança.
  Future<AiWorksheetStatus?> aiStatus(String childId) async =>
      AiWorksheetStatus.tryParse(await _request('/v1/children/$childId/ai-worksheets/status',function:'ai-worksheets'));
  /// Conteúdos da grade de um tema, para afinar o pedido de uma ficha por IA.
  Future<List<TopicContent>> aiContents(String childId,String topicId) async {
    final items=(await _request('/v1/children/$childId/ai-worksheets/contents',function:'ai-worksheets',query:{'topicId':topicId}))['items'];
    if(items is! List)throw const WorksheetException('Não foi possível ler os conteúdos do tema.');
    return items.whereType<Map>().map(TopicContent.fromJson).toList();
  }
  /// Pede a ficha à IA (Premium, 1 por dia; demora alguns segundos). Devolve o RASCUNHO: só chega à criança
  /// depois de o responsável a rever e disponibilizar ([publishAiDraft]). Repetir o mesmo [requestId] não cria outra.
  Future<AiWorksheetResult> createAiWorksheet(String childId,{required String subjectId,required String topicId,required int questionCount,required String requestId,String? contentId,String? details}) async {
    final result=AiWorksheetResult.tryParse(await _request('/v1/children/$childId/ai-worksheets',function:'ai-worksheets',
      method:HttpMethod.post,body:{'subjectId':subjectId,'topicId':topicId,'questionCount':questionCount,'clientRequestId':requestId,
        if(contentId!=null)'contentId':contentId,if(details!=null&&details.trim().isNotEmpty)'details':details.trim()}));
    if(result==null)throw const WorksheetException('Não foi possível confirmar a criação da ficha. Tenta novamente.');
    return result;
  }
  Future<AiWorksheetDraft> aiDraft(String childId,String requestId) async {
    final draft=AiWorksheetDraft.tryParse(await _request('/v1/children/$childId/ai-worksheets/drafts/$requestId',function:'ai-worksheets'));
    if(draft==null)throw const WorksheetException('Não foi possível abrir a ficha. Tenta novamente.');
    return draft;
  }
  /// Grava as correções do responsável ([content] no formato das fichas).
  Future<void> saveAiDraft(String childId,String requestId,{required String title,required Map<String,dynamic> content}) async {
    final result=await _request('/v1/children/$childId/ai-worksheets/drafts/$requestId',function:'ai-worksheets',
      method:HttpMethod.put,body:{'title':title,'content':content});
    if(result['requestId']!=requestId)throw const WorksheetException('Não foi possível confirmar as alterações. Tenta novamente.');
  }
  /// Descarta o rascunho por disponibilizar. Devolve true se não gastou crédito (primeiro descarte da janela).
  Future<bool> discardAiDraft(String childId,String requestId) async {
    final result=await _request('/v1/children/$childId/ai-worksheets/drafts/$requestId/discard',function:'ai-worksheets',
      method:HttpMethod.post,body:const {});
    if(result['requestId']!=requestId)throw const WorksheetException('Não foi possível descartar a ficha. Tenta novamente.');
    return result['refunded']==true;
  }
  /// Cria a ficha a partir do rascunho (já corrigido) e atribui-a à criança.
  Future<AiMix> publishAiDraft(String childId,String requestId,{String writtenAnswerMode='typed'}) async {
    final result=await _request('/v1/children/$childId/ai-worksheets/drafts/$requestId/publish',function:'ai-worksheets',
      method:HttpMethod.post,body:{'writtenAnswerMode':writtenAnswerMode});
    if(result['worksheetVersionId'] is! String)throw const WorksheetException('Não foi possível confirmar a disponibilização da ficha. Vê no espaço da criança se já chegou.');
    return AiMix.parse(result['mix']);
  }
  Future<List<Map>> _list(String path,[Map<String,dynamic>? filters]) async {
    final items=<Map>[];String? cursor;final seen=<String>{};
    do {
      final result=await _request(path,query:{...?filters,if(cursor!=null)'cursor':cursor});
      final page=result['items'];
      if(page is! List || page.any((item)=>item is! Map))throw const WorksheetException('Não foi possível ler o catálogo.');
      items.addAll(page.cast<Map>());
      final next=result['nextCursor'];
      if(next!=null && (next is! String || !seen.add(next)))throw const WorksheetException('Não foi possível concluir a consulta.');
      cursor=next as String?;
    }while(cursor!=null);
    return items;
  }
  Future<Map> _request(String path,{String function='worksheets',HttpMethod method=HttpMethod.get,Map<String,dynamic>? query,Map<String,dynamic>? body}) async {
    try {
      var session=client.auth.currentSession;
      if(session?.isExpired==true)session=(await client.auth.refreshSession()).session;
      if(session==null)throw const WorksheetException('A tua sessão terminou. Entra novamente na conta.');
      final capability=parentToken();
      if(capability==null){onParentLocked();throw const WorksheetException('Desbloqueia a área do responsável para continuar.');}
      final response=await client.functions.invoke('$function$path',method:method,queryParameters:query,body:body,
        headers:{'Authorization':'Bearer ${session.accessToken}','X-Parent-Unlock':capability});
      if(response.data is! Map)throw const WorksheetException('Não foi possível confirmar o pedido.');
      return response.data as Map;
    }on WorksheetException{rethrow;}
    on FunctionException catch(error){
      final data=error.details;final payload=data is Map?data['error']:null;
      if(payload is Map && payload['code']=='PARENT_LOCKED')onParentLocked();
      throw WorksheetException(payload is Map && payload['message'] is String?payload['message'] as String:'Não foi possível aceder às fichas.',
        code:payload is Map && payload['code'] is String?payload['code'] as String:null);
    }catch(_){throw const WorksheetException('Não foi possível ligar ao serviço. Tenta novamente.');}
  }
}
