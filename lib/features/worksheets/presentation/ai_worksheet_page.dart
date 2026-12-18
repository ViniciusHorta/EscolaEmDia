import 'package:flutter/material.dart';
import 'ai_draft_review_page.dart';
import '../../../core/theme/area_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/request_id.dart';
import '../../../shared/widgets/app_badge.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../family/domain/family_models.dart';
import '../data/worksheet_service.dart';
import '../domain/worksheet_models.dart';

/// Criar com IA uma ficha só para uma criança Premium (até ao máximo de perguntas, 1 por dia).
/// O servidor sorteia quantas perguntas saem de cada tipo, conforme o ano e a disciplina.
class AiWorksheetPage extends StatefulWidget {
  const AiWorksheetPage({super.key,required this.child,required this.service,required this.onClose,required this.onViewChild,this.initialSubjectId,this.initialTopicId});
  final ChildProfile child;
  final WorksheetService service;
  final VoidCallback onClose;
  final Future<void> Function(String) onViewChild;
  final String? initialSubjectId,initialTopicId;
  @override State<AiWorksheetPage> createState()=>_AiWorksheetPageState();
}

class _AiWorksheetPageState extends State<AiWorksheetPage> {
  List<SchoolSubject> subjects=[];
  List<SchoolTopic> topics=[];
  SchoolSubject? subject;
  SchoolTopic? topic;
  List<TopicContent> contents=[];
  TopicContent? content;
  bool loadingContents=false;
  final detailsController=TextEditingController();
  static const detailsMax=500;
  int contentsGeneration=0;
  AiWorksheetStatus? status;
  /// Ficha gerada a rever (ainda não chegou à criança) e, depois de disponibilizada, o sorteio dos tipos.
  AiWorksheetDraft? draft;
  AiMix? published;
  bool loading=true,creating=false,loadingTopics=false;
  String? error;
  int? count;
  String requestId=newRequestId();
  int generation=0;

  @override void initState(){super.initState();load();}
  @override void dispose(){detailsController.dispose();super.dispose();}

  Future<void> load() async {
    setState((){loading=true;error=null;});
    try{
      final data=await Future.wait([widget.service.subjects(schoolYear:widget.child.schoolYear),widget.service.aiStatus(widget.child.id)]);
      if(!mounted)return;
      final list=data[0] as List<SchoolSubject>;
      final current=data[1] as AiWorksheetStatus?;
      final initial=list.where((s)=>s.id==widget.initialSubjectId).firstOrNull;
      setState((){subjects=list;status=current;count??=current?.maxQuestions;if(initial!=null)subject=initial;});
      if(initial!=null)await loadTopics(preferred:widget.initialTopicId);
    }on WorksheetException catch(failure){if(mounted)setState(()=>error=failure.message);}
    finally{if(mounted)setState(()=>loading=false);}
  }

  Future<void> loadTopics({String? preferred}) async {
    final target=subject;if(target==null)return;
    final current=++generation;
    setState((){loadingTopics=true;topics=[];topic=null;error=null;});
    try{
      final data=await widget.service.topics(target.id,widget.child.schoolYear);
      if(mounted&&current==generation){
        setState((){topics=data;topic=data.where((t)=>t.id==preferred).firstOrNull;});
        if(topic!=null)loadContents();
      }
    }on WorksheetException catch(failure){if(mounted&&current==generation)setState(()=>error=failure.message);}
    finally{if(mounted&&current==generation)setState(()=>loadingTopics=false);}
  }

  /// Conteúdos do tema escolhido (opcionais: sem eles a ficha cobre o tema todo).
  Future<void> loadContents() async {
    final target=topic;
    final current=++contentsGeneration;
    setState((){contents=[];content=null;loadingContents=target!=null;});
    if(target==null)return;
    try{
      final data=await widget.service.aiContents(widget.child.id,target.id);
      if(mounted&&current==contentsGeneration)setState(()=>contents=data);
    }catch(_){/* Sem conteúdos a ficha cobre o tema todo. */}
    finally{if(mounted&&current==contentsGeneration)setState(()=>loadingContents=false);}
  }

  bool get canCreate=>!creating&&!loading&&subject!=null&&topic!=null&&count!=null&&(status?.available??false);

  Future<void> create() async {
    if(!canCreate)return;
    setState((){creating=true;error=null;});
    try{
      final created=await widget.service.createAiWorksheet(widget.child.id,
        subjectId:subject!.id,topicId:topic!.id,questionCount:count!,requestId:requestId,
        contentId:content?.id,details:detailsController.text);
      // A ficha ainda não chegou à criança: o responsável vê-a e corrige-a primeiro.
      final created0=await widget.service.aiDraft(widget.child.id,created.requestId);
      if(mounted)setState(()=>draft=created0);
    }on WorksheetException catch(failure){
      if(!mounted)return;
      // Sem resposta do servidor (falha de rede) mantém-se o pedido: repetir não cria uma segunda ficha.
      // Com resposta do servidor o pedido terminou, por isso o próximo toque é um pedido novo.
      if(failure.code!=null)requestId=newRequestId();
      setState(()=>error=failure.message);
      try{final fresh=await widget.service.aiStatus(widget.child.id);if(mounted)setState(()=>status=fresh);}catch(_){}
    }finally{if(mounted)setState(()=>creating=false);}
  }

  /// Continua a rever um rascunho que ficou por disponibilizar.
  Future<void> openDraft(String requestId) async {
    if(creating)return;
    setState((){creating=true;error=null;});
    try{
      final data=await widget.service.aiDraft(widget.child.id,requestId);
      if(mounted)setState(()=>draft=data);
    }on WorksheetException catch(failure){if(mounted)setState(()=>error=failure.message);}
    finally{if(mounted)setState(()=>creating=false);}
  }

  Future<void> closeDraft() async {
    setState(()=>draft=null);
    try{final fresh=await widget.service.aiStatus(widget.child.id);if(mounted)setState(()=>status=fresh);}catch(_){}
  }

  Future<void> viewChild() async {
    try{await widget.onViewChild(widget.child.id);}
    catch(_){if(mounted)setState(()=>error='Não foi possível abrir o espaço infantil. Tenta novamente.');}
  }

  Widget shell({required Widget body,String title='Ficha com IA'})=>Scaffold(
    backgroundColor:context.area.background,
    body:Column(children:[
      SafeArea(bottom:false,child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:720),
        child:Padding(padding:const EdgeInsets.fromLTRB(8,6,16,8),child:Row(children:[
          IconButton(onPressed:creating?null:widget.onClose,tooltip:'Voltar',iconSize:28,icon:const Icon(Icons.arrow_back_rounded)),
          const SizedBox(width:4),
          Expanded(child:Semantics(header:true,child:Text(title,maxLines:1,overflow:TextOverflow.ellipsis,
            style:const TextStyle(fontSize:21,fontWeight:FontWeight.w700,color:AppColors.text)))),
        ]))))),
      Expanded(child:SingleChildScrollView(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:720),
        child:Padding(padding:EdgeInsets.fromLTRB(MediaQuery.sizeOf(context).width<640?16:32,16,MediaQuery.sizeOf(context).width<640?16:32,32),child:body))))),
    ]),
  );

  Widget sectionTitle(String text)=>Padding(padding:const EdgeInsets.only(top:24,bottom:10),
    child:Semantics(header:true,child:Text(text,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w700,color:AppColors.text))));

  Widget notice(String text,{bool strong=false})=>Padding(padding:const EdgeInsets.only(top:14),child:AppCard(
    padding:const EdgeInsets.all(16),color:strong?const Color(0xFFFFF3CC):context.area.soft,
    child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Icon(strong?Icons.lock_clock_rounded:Icons.info_outline_rounded,color:strong?AppColors.amber:context.area.primary),
      const SizedBox(width:12),
      Expanded(child:Text(text,style:const TextStyle(fontSize:14,height:1.4,color:AppColors.text))),
    ])));

  Widget feedback()=>error==null?const SizedBox.shrink():Padding(padding:const EdgeInsets.only(top:16),
    child:Semantics(liveRegion:true,child:Container(padding:const EdgeInsets.all(16),
      decoration:BoxDecoration(color:AppColors.coralSoft,borderRadius:BorderRadius.circular(20)),
      child:Text(error!,style:const TextStyle(color:AppColors.text)))));

  String? get availabilityText{
    final current=status;
    if(current==null)return null;
    if(current.trial){
      if(current.available||current.draft!=null)return null;
      return 'Já usaste a ficha de experiência com IA. Com o Premium crias uma por dia para ${widget.child.displayName}.';
    }
    if(!current.isPremium)return 'As fichas criadas por IA são só para crianças com Premium.';
    if(!current.available&&current.draft!=null)return null;
    if(!current.available)return 'Já usaste as fichas com IA de hoje para ${widget.child.displayName}. Amanhã podes criar mais.';
    return null;
  }

  @override Widget build(BuildContext context){
    if(published!=null)return done(published!);
    final reviewing=draft;
    if(reviewing!=null){
      return AiDraftReviewPage(key:ValueKey('draft-${reviewing.requestId}'),child:widget.child,draft:reviewing,service:widget.service,
        onClose:closeDraft,onPublished:(mix)=>setState((){published=mix;draft=null;}));
    }
    final name=widget.child.displayName;
    final blocked=availabilityText;
    final maxQuestions=status?.maxQuestions??12;
    final options=[for(var n=maxQuestions<4?1:4;n<=maxQuestions;n++)n];
    return shell(body:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Wrap(spacing:8,runSpacing:8,children:[
        AppBadge(label:'Para $name • ${widget.child.schoolYear}.º ano',icon:Icons.workspace_premium_rounded,background:context.area.soft,color:AppColors.text),
        AppBadge(label:status?.trial==true?'Experiência grátis':'Premium',icon:Icons.auto_awesome_rounded,background:const Color(0xFFFFF3CC),color:AppColors.amber),
      ]),
      const SizedBox(height:16),
      const Text('Cria uma ficha só para esta criança',style:TextStyle(fontSize:28,height:1.2,fontWeight:FontWeight.w800,color:AppColors.text)),
      const SizedBox(height:8),
      const Text('A IA escreve a ficha sobre o tema que escolheres e só tu e a criança a veem. '
        'O tipo de perguntas (escolha múltipla, verdadeiro/falso, completar e resposta aberta) é escolhido por nós, adequado ao ano e à disciplina.',
        style:TextStyle(fontSize:16,height:1.45,color:AppColors.muted)),
      if(status?.draft!=null)Padding(padding:const EdgeInsets.only(top:14),child:AppCard(
        padding:const EdgeInsets.all(16),color:const Color(0xFFFFF3CC),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Tens uma ficha por rever: «${status!.draft!.title}»',style:const TextStyle(fontSize:15,fontWeight:FontWeight.w700,color:AppColors.text)),
          const SizedBox(height:4),
          Text('Ainda não chegou a ${widget.child.displayName}. Vê a ficha, corrige o que quiseres e disponibiliza-a.',
            style:const TextStyle(fontSize:14,height:1.4,color:AppColors.text)),
          const SizedBox(height:10),
          FilledButton(onPressed:creating?null:()=>openDraft(status!.draft!.requestId),child:const Text('Rever a ficha')),
        ]))),
      if(blocked!=null)notice(blocked,strong:true),
      if(loading)const Padding(padding:EdgeInsets.all(32),child:Center(child:CircularProgressIndicator(semanticsLabel:'A carregar')))
      else ...[
        sectionTitle('Disciplina'),
        if(subjects.isEmpty)const Text('Ainda não há disciplinas disponíveis para este ano.',style:TextStyle(color:AppColors.muted))
        else Wrap(spacing:10,runSpacing:10,children:[for(final item in subjects)ChoiceChip(
          label:Text(item.name),selected:subject?.id==item.id,
          onSelected:creating?null:(_){if(subject?.id==item.id)return;setState((){subject=item;contents=[];content=null;});loadTopics();})]),
        sectionTitle('Tema'),
        if(subject==null)const Text('Escolhe uma disciplina para ver os temas.',style:TextStyle(color:AppColors.muted))
        else if(loadingTopics)const Padding(padding:EdgeInsets.all(16),child:Center(child:CircularProgressIndicator(semanticsLabel:'A carregar os temas')))
        else if(topics.isEmpty)const Text('Ainda não existem temas para esta disciplina e ano.',style:TextStyle(color:AppColors.muted))
        else AppCard(padding:const EdgeInsets.symmetric(vertical:6),child:Column(children:[
          for(final item in topics)ListTile(
            title:Text(item.name,style:TextStyle(fontWeight:topic?.id==item.id?FontWeight.w700:FontWeight.w500)),
            leading:Icon(topic?.id==item.id?Icons.radio_button_checked_rounded:Icons.radio_button_unchecked_rounded,
              color:topic?.id==item.id?context.area.primary:AppColors.muted),
            selected:topic?.id==item.id,enabled:!creating,
            onTap:()=>setState((){if(topic?.id==item.id)return;topic=item;loadContents();})),
        ])),
        if(topic!=null&&loadingContents)const Padding(padding:EdgeInsets.only(top:16),child:Center(child:CircularProgressIndicator(semanticsLabel:'A carregar os conteúdos')))
        else if(topic!=null&&contents.isNotEmpty)...[
          sectionTitle('Conteúdo (opcional)'),
          const Padding(padding:EdgeInsets.only(bottom:10),child:Text('Para focar a ficha num ponto do tema. Sem escolher, cobre o tema todo.',
            style:TextStyle(fontSize:14,color:AppColors.muted))),
          Wrap(spacing:10,runSpacing:10,children:[for(final item in contents)ChoiceChip(
            label:Text(item.name),selected:content?.id==item.id,
            onSelected:creating?null:(on)=>setState(()=>content=on?item:null))]),
        ],
        sectionTitle('Mais detalhes (opcional)'),
        TextField(
          controller:detailsController,enabled:!creating,maxLength:detailsMax,minLines:3,maxLines:5,
          textInputAction:TextInputAction.newline,
          decoration:InputDecoration(
            hintText:'Ex.: ${widget.child.displayName} confunde frações com números decimais; usar exemplos de futebol.',
            filled:true,fillColor:context.area.soft,
            border:OutlineInputBorder(borderRadius:BorderRadius.circular(20),borderSide:BorderSide.none),
            focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(20),borderSide:BorderSide(color:context.area.primary,width:2)))),
        sectionTitle('Número de perguntas'),
        Wrap(spacing:10,runSpacing:10,children:[for(final n in options)ChoiceChip(
          label:Text('$n'),selected:count==n,onSelected:creating?null:(_)=>setState(()=>count=n))]),
        feedback(),
        if(creating)notice('A criar a ficha de $name… pode demorar até dois minutos. Não feches esta página.')
        else ...[
          const SizedBox(height:24),
          AppButton(label:'Criar ficha com IA',icon:Icons.auto_awesome_rounded,loading:creating,onPressed:canCreate?create:null),
          const SizedBox(height:6),
          Text(status?.trial==true
            ? 'Experiência grátis: ${status!.trialTotal} ficha${status!.trialTotal==1?'':'s'} com IA, até ${status!.maxQuestions} perguntas. Com o Premium crias uma por dia.'
            : 'Podes criar ${status?.dailyLimit??1} ficha${(status?.dailyLimit??1)==1?'':'s'} por dia para cada criança.',textAlign:TextAlign.center,
            style:const TextStyle(fontSize:14,color:AppColors.muted)),
        ],
      ],
    ]));
  }

  Widget done(AiMix created){
    final name=widget.child.displayName;
    final parts=[
      (created.choice,'escolha múltipla'),(created.trueFalse,'verdadeiro/falso'),
      (created.short,'completar'),(created.open,'resposta escrita'),
    ].where((p)=>p.$1>0).toList();
    return shell(title:'Ficha disponibilizada',body:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Container(
        padding:const EdgeInsets.fromLTRB(24,24,24,28),
        decoration:BoxDecoration(borderRadius:BorderRadius.circular(36),
          gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[context.area.soft,context.area.tint])),
        child:Column(children:[
          const AppBadge(label:'Ficha disponibilizada!',icon:Icons.check_circle_outline_rounded,background:Color(0xFF10B981),color:Colors.white),
          const SizedBox(height:20),
          Semantics(header:true,child:Text('Ficha pronta para $name!',textAlign:TextAlign.center,
            style:const TextStyle(fontSize:28,height:1.2,fontWeight:FontWeight.w800,color:AppColors.text))),
          const SizedBox(height:10),
          Text('${subject?.name??''} • ${topic?.name??''}${content==null?'':' • ${content!.name}'}\nJá está disponível no espaço de $name.',textAlign:TextAlign.center,
            style:const TextStyle(fontSize:16,height:1.5,color:AppColors.muted)),
          if(parts.isNotEmpty)...[
            const SizedBox(height:16),
            Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:8,children:[
              for(final p in parts)AppBadge(label:'${p.$1} ${p.$2}',background:Colors.white,color:AppColors.text)]),
          ],
        ]),
      ),
      const SizedBox(height:20),
      if(error!=null)feedback(),
      AppButton(label:'Ver o espaço de $name',icon:Icons.child_care_rounded,onPressed:viewChild),
      const SizedBox(height:10),
      AppButton(label:'Voltar',variant:AppButtonVariant.neutral,onPressed:widget.onClose),
    ]));
  }
}
