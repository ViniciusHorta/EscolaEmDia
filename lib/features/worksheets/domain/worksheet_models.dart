class SchoolSubject {
  const SchoolSubject(this.id, this.name);
  final String id;
  final String name;
  factory SchoolSubject.fromJson(Map value) => SchoolSubject(value['id'] as String, value['name'] as String);
}
class SchoolTopic {
  const SchoolTopic(this.id, this.name);
  final String id;
  final String name;
  factory SchoolTopic.fromJson(Map value) => SchoolTopic(value['id'] as String, value['name'] as String);
}
class WorksheetSummary {
  const WorksheetSummary({required this.id,required this.versionId,required this.title,required this.subjectName,required this.schoolYear,required this.questionCount,required this.choiceCount,required this.writtenCount,required this.topicNames,required this.isSample,this.accessTier='premium',this.timesCompleted,this.lastCompletedAt});
  final String id,versionId,title,subjectName;
  final int schoolYear,questionCount,choiceCount,writtenCount;
  final List<String> topicNames;
  final bool isSample;
  /// free | premium. Fichas Premium só podem ser disponibilizadas a crianças Premium.
  final String accessTier;
  bool get isPremium => accessTier=='premium';
  /// Quantas vezes a criança escolhida já entregou esta ficha (null quando o pedido não indicou criança).
  final int? timesCompleted;
  final DateTime? lastCompletedAt;
  String get sizeLabel => questionCount<=4 ? 'Curta' : questionCount<=8 ? 'Normal' : 'Longa';
  factory WorksheetSummary.fromJson(Map value) => WorksheetSummary(
    id:value['id'] as String,versionId:value['versionId'] as String,title:value['title'] as String,
    subjectName:value['subjectName'] as String,schoolYear:value['schoolYear'] as int,
    questionCount:value['questionCount'] as int,choiceCount:value['choiceCount'] as int,writtenCount:value['writtenCount'] as int,
    topicNames:(value['topicNames'] as List).cast<String>(),isSample:value['isSample']==true,accessTier:value['accessTier'] as String? ?? 'premium',
    timesCompleted:(value['childHistory'] as Map?)?['timesCompleted'] as int?,
    lastCompletedAt:switch((value['childHistory'] as Map?)?['lastCompletedAt']){final String at=>DateTime.parse(at).toLocal(),_=>null});
}
class AssignedWorksheet {
  const AssignedWorksheet({required this.id,required this.childId,required this.worksheet,required this.assignedAt,this.activeAttemptId,this.latestAttemptId,this.latestAttemptStatus,this.latestAttemptNumber,this.latestCompletedAttemptId,this.latestCompletedAttemptNumber});
  final String id,childId;
  final String? activeAttemptId,latestAttemptId,latestAttemptStatus,latestCompletedAttemptId;
  final int? latestAttemptNumber,latestCompletedAttemptNumber;
  bool get canRepeat => activeAttemptId==null && latestAttemptId!=null && latestAttemptStatus=='completed';
  final WorksheetSummary worksheet;
  final DateTime assignedAt;
  factory AssignedWorksheet.fromJson(Map value) => AssignedWorksheet(id:value['id'] as String,
    childId:value['childId'] as String,worksheet:WorksheetSummary.fromJson(value['worksheet'] as Map),
    assignedAt:DateTime.parse(value['assignedAt'] as String),activeAttemptId:value['activeAttemptId'] as String?,latestAttemptId:value['latestAttemptId'] as String?,latestAttemptStatus:value['latestAttemptStatus'] as String?,latestAttemptNumber:value['latestAttemptNumber'] as int?,
    latestCompletedAttemptId:value['latestCompletedAttemptId'] as String?,latestCompletedAttemptNumber:value['latestCompletedAttemptNumber'] as int?);
}

/// Rascunho de ficha por IA à espera de revisão do responsável.
class AiDraftSummary {
  const AiDraftSummary({required this.requestId,required this.title});
  final String requestId,title;
  static AiDraftSummary? tryParse(Object? value){
    if(value is! Map||value['requestId'] is! String)return null;
    return AiDraftSummary(requestId:value['requestId'] as String,title:'${value['title']??'Ficha com IA'}');
  }
}

/// Estado das fichas criadas por IA para uma criança (vaga do dia, máximo de perguntas, rascunho por rever).
class AiWorksheetStatus {
  const AiWorksheetStatus({required this.plan,required this.maxQuestions,required this.dailyLimit,required this.usedToday,required this.available,this.draft,this.trial=false,this.trialTotal=0,this.trialUsed=0});
  final String plan;
  final int maxQuestions,dailyLimit,usedToday;
  final bool available;
  /// Plano Free com ficha de experiência ligada (limite no admin): conta no total, não por dia.
  final bool trial;
  final int trialTotal,trialUsed;
  /// Ficha já gerada que o responsável ainda não disponibilizou à criança.
  final AiDraftSummary? draft;
  bool get isPremium => plan=='premium';
  static AiWorksheetStatus? tryParse(Object? value){
    if(value is! Map||value['plan'] is! String)return null;
    int? n(Object? v)=>v is num?v.toInt():null;
    final max=n(value['maxQuestions']),limit=n(value['dailyLimit']);
    if(max==null||limit==null)return null;
    return AiWorksheetStatus(plan:value['plan'] as String,maxQuestions:max,dailyLimit:limit,
      usedToday:n(value['usedToday']) ?? 0,available:value['available']==true,draft:AiDraftSummary.tryParse(value['draft']),
      trial:value['trial']==true,trialTotal:n(value['trialTotal']) ?? 0,trialUsed:n(value['trialUsed']) ?? 0);
  }
}

/// Quantas perguntas saíram de cada tipo no sorteio: escolha múltipla, verdadeiro/falso, completar e resposta aberta.
class AiMix {
  const AiMix({this.choice=0,this.trueFalse=0,this.short=0,this.open=0});
  final int choice,trueFalse,short,open;
  int get total=>choice+trueFalse+short+open;
  static AiMix parse(Object? mix){
    int n(String key)=>mix is Map&&mix[key] is num?(mix[key] as num).toInt():0;
    return AiMix(choice:n('mc'),trueFalse:n('tf'),short:n('short'),open:n('open'));
  }
}

/// Resposta ao pedir a ficha: o rascunho foi gerado ([requestId]) mas ainda não chegou à criança.
class AiWorksheetResult {
  const AiWorksheetResult({required this.requestId,this.mix=const AiMix()});
  final String requestId;
  final AiMix mix;
  static AiWorksheetResult? tryParse(Object? value){
    if(value is! Map||value['requestId'] is! String)return null;
    return AiWorksheetResult(requestId:value['requestId'] as String,mix:AiMix.parse(value['mix']));
  }
}

/// Ficha gerada, para o responsável rever e corrigir antes de a disponibilizar.
class AiWorksheetDraft {
  const AiWorksheetDraft({required this.requestId,required this.title,required this.status,required this.content,required this.mix,this.subjectName,this.topicName,this.contentName,this.discardFree=false});
  final String requestId,title,status;
  /// Descartar este rascunho não gasta crédito (o primeiro da janela: dia, ou ficha de experiência).
  final bool discardFree;
  /// Mesmo formato das fichas: {instructions?, text?, questions:[…]}.
  final Map content;
  final AiMix mix;
  final String? subjectName,topicName,contentName;
  bool get isReady=>status=='ready';
  static AiWorksheetDraft? tryParse(Object? value){
    if(value is! Map||value['requestId'] is! String||value['content'] is! Map||value['content']['questions'] is! List)return null;
    return AiWorksheetDraft(requestId:value['requestId'] as String,title:'${value['title']??'Ficha com IA'}',status:'${value['status']}',
      content:value['content'] as Map,mix:AiMix.parse(value['mix']),subjectName:value['subjectName'] as String?,
      topicName:value['topicName'] as String?,contentName:value['contentName'] as String?,discardFree:value['discardFree']==true);
  }
}

/// Conteúdo da grade curricular dentro de um tema (ex.: «Frações equivalentes»).
class TopicContent {
  const TopicContent(this.id,this.name);
  final String id,name;
  factory TopicContent.fromJson(Map value)=>TopicContent(value['id'] as String,value['name'] as String);
}
