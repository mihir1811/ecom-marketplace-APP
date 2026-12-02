import '../localized_message.dart';

/// Copy for reporting content and blocking people (chat, reviews, live
/// comments, AI replies). Required by Google Play's User Generated Content
/// and AI-Generated Content policies.
abstract final class SafetyL10n {
  static const report = 'safety.report';
  static const moreOptions = 'safety.moreOptions';
  static const reportUser = 'safety.reportUser';
  static const reportMessage = 'safety.reportMessage';
  static const reportReview = 'safety.reportReview';
  static const reportComment = 'safety.reportComment';
  static const reportAiReply = 'safety.reportAiReply';
  static const reportSubtitle = 'safety.reportSubtitle';
  static const reportAiSubtitle = 'safety.reportAiSubtitle';
  static const reasonSpam = 'safety.reason.spam';
  static const reasonHarassment = 'safety.reason.harassment';
  static const reasonScam = 'safety.reason.scam';
  static const reasonCounterfeit = 'safety.reason.counterfeit';
  static const reasonInappropriate = 'safety.reason.inappropriate';
  static const reasonAiHarmful = 'safety.reason.aiHarmful';
  static const reasonAiWrong = 'safety.reason.aiWrong';
  static const reasonOther = 'safety.reason.other';
  static const detailsHint = 'safety.detailsHint';
  static const sendReport = 'safety.sendReport';
  static const reportSent = 'safety.reportSent';
  static const reportSentHidden = 'safety.reportSentHidden';
  static const reportFailed = 'safety.reportFailed';
  static const chooseReason = 'safety.chooseReason';
  static const signInToReport = 'safety.signInToReport';
  static const signInToReportBody = 'safety.signInToReportBody';
  static const signIn = 'safety.signIn';
  static const block = 'safety.block';
  static const blockTitle = 'safety.blockTitle';
  static const blockBody = 'safety.blockBody';
  static const blockConfirm = 'safety.blockConfirm';
  static const blocked = 'safety.blocked';
  static const unblock = 'safety.unblock';
  static const unblocked = 'safety.unblocked';
  static const blockFailed = 'safety.blockFailed';
  static const unblockFailed = 'safety.unblockFailed';
  static const blockedBanner = 'safety.blockedBanner';
  static const blockedUsers = 'safety.blockedUsers';
  static const blockedUsersCaption = 'safety.blockedUsersCaption';
  static const blockedUsersEmpty = 'safety.blockedUsersEmpty';
  static const hideAuthor = 'safety.hideAuthor';
  static const someone = 'safety.someone';
  static const kycTitle = 'safety.kyc.title';
  static const kycBody = 'safety.kyc.body';
  static const kycConsent = 'safety.kyc.consent';
  static const kycConsentRequired = 'safety.kyc.consentRequired';
}

const safetyMessages = <String, LocalizedMessage>{
  SafetyL10n.report: LocalizedMessage(
    english: 'Report',
    hindi: 'रिपोर्ट करें',
    gujarati: 'રિપોર્ટ કરો',
  ),
  SafetyL10n.moreOptions: LocalizedMessage(
    english: 'More options',
    hindi: 'और विकल्प',
    gujarati: 'વધુ વિકલ્પો',
  ),
  SafetyL10n.reportUser: LocalizedMessage(
    english: 'Report {name}',
    hindi: '{name} की रिपोर्ट करें',
    gujarati: '{name} ની રિપોર્ટ કરો',
  ),
  SafetyL10n.reportMessage: LocalizedMessage(
    english: 'Report message',
    hindi: 'संदेश की रिपोर्ट करें',
    gujarati: 'સંદેશની રિપોર્ટ કરો',
  ),
  SafetyL10n.reportReview: LocalizedMessage(
    english: 'Report review',
    hindi: 'समीक्षा की रिपोर्ट करें',
    gujarati: 'સમીક્ષાની રિપોર્ટ કરો',
  ),
  SafetyL10n.reportComment: LocalizedMessage(
    english: 'Report comment',
    hindi: 'टिप्पणी की रिपोर्ट करें',
    gujarati: 'ટિપ્પણીની રિપોર્ટ કરો',
  ),
  SafetyL10n.reportAiReply: LocalizedMessage(
    english: 'Report this answer',
    hindi: 'इस जवाब की रिपोर्ट करें',
    gujarati: 'આ જવાબની રિપોર્ટ કરો',
  ),
  SafetyL10n.reportSubtitle: LocalizedMessage(
    english:
        'Tell us what is wrong. Reports are private: the other person is not told who reported them.',
    hindi:
        'बताएं क्या गलत है। रिपोर्ट गोपनीय रहती है: सामने वाले को नहीं बताया जाता कि रिपोर्ट किसने की।',
    gujarati:
        'શું ખોટું છે તે જણાવો. રિપોર્ટ ખાનગી રહે છે: સામેની વ્યક્તિને જણાવાતું નથી કે રિપોર્ટ કોણે કર્યો.',
  ),
  SafetyL10n.reportAiSubtitle: LocalizedMessage(
    english:
        'Tell us what is wrong with this AI answer. Our team reviews every report.',
    hindi:
        'बताएं इस AI जवाब में क्या गलत है। हमारी टीम हर रिपोर्ट की समीक्षा करती है।',
    gujarati:
        'આ AI જવાબમાં શું ખોટું છે તે જણાવો. અમારી ટીમ દરેક રિપોર્ટની સમીક્ષા કરે છે.',
  ),
  SafetyL10n.reasonSpam: LocalizedMessage(
    english: 'Spam or unwanted advertising',
    hindi: 'स्पैम या अनचाहा विज्ञापन',
    gujarati: 'સ્પામ અથવા અનિચ્છનીય જાહેરાત',
  ),
  SafetyL10n.reasonHarassment: LocalizedMessage(
    english: 'Harassment, threats or hate',
    hindi: 'उत्पीड़न, धमकी या नफ़रत',
    gujarati: 'હેરાનગતિ, ધમકી અથવા નફરત',
  ),
  SafetyL10n.reasonScam: LocalizedMessage(
    english: 'Scam or fraud',
    hindi: 'घोटाला या धोखाधड़ी',
    gujarati: 'કૌભાંડ અથવા છેતરપિંડી',
  ),
  SafetyL10n.reasonCounterfeit: LocalizedMessage(
    english: 'Fake or misleading product',
    hindi: 'नकली या भ्रामक उत्पाद',
    gujarati: 'નકલી અથવા ગેરમાર્ગે દોરનાર ઉત્પાદન',
  ),
  SafetyL10n.reasonInappropriate: LocalizedMessage(
    english: 'Sexual, violent or offensive content',
    hindi: 'यौन, हिंसक या आपत्तिजनक सामग्री',
    gujarati: 'જાતીય, હિંસક અથવા વાંધાજનક સામગ્રી',
  ),
  SafetyL10n.reasonAiHarmful: LocalizedMessage(
    english: 'Harmful, offensive or unsafe',
    hindi: 'हानिकारक, आपत्तिजनक या असुरक्षित',
    gujarati: 'હાનિકારક, વાંધાજનક અથવા અસુરક્ષિત',
  ),
  SafetyL10n.reasonAiWrong: LocalizedMessage(
    english: 'Wrong or misleading information',
    hindi: 'गलत या भ्रामक जानकारी',
    gujarati: 'ખોટી અથવા ગેરમાર્ગે દોરતી માહિતી',
  ),
  SafetyL10n.reasonOther: LocalizedMessage(
    english: 'Something else',
    hindi: 'कुछ और',
    gujarati: 'બીજું કંઈક',
  ),
  SafetyL10n.detailsHint: LocalizedMessage(
    english: 'Add details (optional)',
    hindi: 'विवरण जोड़ें (वैकल्पिक)',
    gujarati: 'વિગતો ઉમેરો (વૈકલ્પિક)',
  ),
  SafetyL10n.sendReport: LocalizedMessage(
    english: 'Send report',
    hindi: 'रिपोर्ट भेजें',
    gujarati: 'રિપોર્ટ મોકલો',
  ),
  SafetyL10n.reportSent: LocalizedMessage(
    english: 'Report sent. Our team will review it.',
    hindi: 'रिपोर्ट भेज दी गई। हमारी टीम इसकी समीक्षा करेगी।',
    gujarati: 'રિપોર્ટ મોકલાઈ ગયો. અમારી ટીમ તેની સમીક્ષા કરશે.',
  ),
  SafetyL10n.reportSentHidden: LocalizedMessage(
    english: 'Report sent. It is now hidden for you.',
    hindi: 'रिपोर्ट भेज दी गई। अब यह आपको नहीं दिखेगा।',
    gujarati: 'રિપોર્ટ મોકલાઈ ગયો. હવે તે તમને દેખાશે નહીં.',
  ),
  SafetyL10n.reportFailed: LocalizedMessage(
    english: 'Could not send the report. Please try again.',
    hindi: 'रिपोर्ट नहीं भेजी जा सकी। कृपया फिर से कोशिश करें।',
    gujarati: 'રિપોર્ટ મોકલી શકાયો નહીં. કૃપા કરીને ફરી પ્રયાસ કરો.',
  ),
  SafetyL10n.chooseReason: LocalizedMessage(
    english: 'Choose a reason',
    hindi: 'एक कारण चुनें',
    gujarati: 'એક કારણ પસંદ કરો',
  ),
  SafetyL10n.signInToReport: LocalizedMessage(
    english: 'Sign in to report',
    hindi: 'रिपोर्ट करने के लिए साइन इन करें',
    gujarati: 'રિપોર્ટ કરવા માટે સાઇન ઇન કરો',
  ),
  SafetyL10n.signInToReportBody: LocalizedMessage(
    english:
        'Reports are linked to your account so our team can follow up with you.',
    hindi:
        'रिपोर्ट आपके खाते से जुड़ी होती है ताकि हमारी टीम आपसे संपर्क कर सके।',
    gujarati:
        'રિપોર્ટ તમારા ખાતા સાથે જોડાયેલ હોય છે જેથી અમારી ટીમ તમારો સંપર્ક કરી શકે.',
  ),
  SafetyL10n.signIn: LocalizedMessage(
    english: 'Sign in',
    hindi: 'साइन इन करें',
    gujarati: 'સાઇન ઇન કરો',
  ),
  SafetyL10n.block: LocalizedMessage(
    english: 'Block {name}',
    hindi: '{name} को ब्लॉक करें',
    gujarati: '{name} ને બ્લોક કરો',
  ),
  SafetyL10n.blockTitle: LocalizedMessage(
    english: 'Block {name}?',
    hindi: '{name} को ब्लॉक करें?',
    gujarati: '{name} ને બ્લોક કરવું છે?',
  ),
  SafetyL10n.blockBody: LocalizedMessage(
    english:
        'Their conversations and comments will be hidden, you will not get alerts from them and you cannot message each other. You can unblock them any time in Settings.',
    hindi:
        'उनकी बातचीत और टिप्पणियाँ छिप जाएँगी, आपको उनसे सूचनाएँ नहीं मिलेंगी और आप एक-दूसरे को संदेश नहीं भेज पाएँगे। आप सेटिंग्स में कभी भी अनब्लॉक कर सकते हैं।',
    gujarati:
        'તેમની વાતચીત અને ટિપ્પણીઓ છુપાઈ જશે, તમને તેમના તરફથી સૂચનાઓ નહીં મળે અને તમે એકબીજાને સંદેશ મોકલી શકશો નહીં. તમે સેટિંગ્સમાં ગમે ત્યારે અનબ્લોક કરી શકો છો.',
  ),
  SafetyL10n.blockConfirm: LocalizedMessage(
    english: 'Block',
    hindi: 'ब्लॉक करें',
    gujarati: 'બ્લોક કરો',
  ),
  SafetyL10n.blocked: LocalizedMessage(
    english: '{name} is blocked',
    hindi: '{name} ब्लॉक है',
    gujarati: '{name} બ્લોક છે',
  ),
  SafetyL10n.unblock: LocalizedMessage(
    english: 'Unblock',
    hindi: 'अनब्लॉक करें',
    gujarati: 'અનબ્લોક કરો',
  ),
  SafetyL10n.unblocked: LocalizedMessage(
    english: '{name} is unblocked',
    hindi: '{name} अनब्लॉक हो गया',
    gujarati: '{name} અનબ્લોક થયું',
  ),
  SafetyL10n.blockFailed: LocalizedMessage(
    english: 'Could not block {name}. Please try again.',
    hindi: '{name} को ब्लॉक नहीं किया जा सका। कृपया फिर से कोशिश करें।',
    gujarati: '{name}ને બ્લોક કરી શકાયું નહીં. કૃપા કરીને ફરી પ્રયાસ કરો.',
  ),
  SafetyL10n.unblockFailed: LocalizedMessage(
    english: 'Could not unblock {name}. Please try again.',
    hindi: '{name} को अनब्लॉक नहीं किया जा सका। कृपया फिर से कोशिश करें।',
    gujarati: '{name}ને અનબ્લોક કરી શકાયું નહીં. કૃપા કરીને ફરી પ્રયાસ કરો.',
  ),
  SafetyL10n.blockedBanner: LocalizedMessage(
    english: 'You blocked {name}. Unblock to send messages.',
    hindi: 'आपने {name} को ब्लॉक किया है। संदेश भेजने के लिए अनब्लॉक करें।',
    gujarati: 'તમે {name} ને બ્લોક કર્યું છે. સંદેશ મોકલવા માટે અનબ્લોક કરો.',
  ),
  SafetyL10n.blockedUsers: LocalizedMessage(
    english: 'Blocked users',
    hindi: 'ब्लॉक किए गए उपयोगकर्ता',
    gujarati: 'બ્લોક કરેલા વપરાશકર્તાઓ',
  ),
  SafetyL10n.blockedUsersCaption: LocalizedMessage(
    english: 'People you have blocked in chat and live shows',
    hindi: 'जिन लोगों को आपने चैट और लाइव शो में ब्लॉक किया है',
    gujarati: 'જે લોકોને તમે ચેટ અને લાઇવ શોમાં બ્લોક કર્યા છે',
  ),
  SafetyL10n.blockedUsersEmpty: LocalizedMessage(
    english: 'You have not blocked anyone.',
    hindi: 'आपने किसी को ब्लॉक नहीं किया है।',
    gujarati: 'તમે કોઈને બ્લોક કર્યા નથી.',
  ),
  SafetyL10n.hideAuthor: LocalizedMessage(
    english: 'Block {name}',
    hindi: '{name} को ब्लॉक करें',
    gujarati: '{name} ને બ્લોક કરો',
  ),
  SafetyL10n.kycTitle: LocalizedMessage(
    english: 'Why we ask for PAN and Aadhaar',
    hindi: 'हम PAN और आधार क्यों माँगते हैं',
    gujarati: 'અમે PAN અને આધાર શા માટે માંગીએ છીએ',
  ),
  SafetyL10n.kycBody: LocalizedMessage(
    english:
        'GemWorld collects your PAN number, PAN card photo and Aadhaar number only to verify your business before you can sell. They are sent securely to GemWorld, checked by our verification team, never shown to buyers or other sellers, and kept only as long as the law requires. Details are in our Privacy Policy.',
    hindi:
        'GemWorld आपका PAN नंबर, PAN कार्ड की फ़ोटो और आधार नंबर केवल बेचने से पहले आपके व्यवसाय के सत्यापन के लिए लेता है। ये सुरक्षित रूप से GemWorld को भेजे जाते हैं, हमारी सत्यापन टीम इन्हें जाँचती है, ये खरीदारों या अन्य विक्रेताओं को कभी नहीं दिखाए जाते और केवल कानून द्वारा आवश्यक समय तक रखे जाते हैं। विवरण हमारी गोपनीयता नीति में है।',
    gujarati:
        'GemWorld તમારો PAN નંબર, PAN કાર્ડનો ફોટો અને આધાર નંબર ફક્ત વેચાણ પહેલાં તમારા વ્યવસાયની ચકાસણી માટે લે છે. તે સુરક્ષિત રીતે GemWorld ને મોકલાય છે, અમારી ચકાસણી ટીમ તેને તપાસે છે, તે ખરીદદારો કે અન્ય વિક્રેતાઓને ક્યારેય બતાવાતા નથી અને કાયદા મુજબ જરૂરી હોય ત્યાં સુધી જ રાખવામાં આવે છે. વિગતો અમારી ગોપનીયતા નીતિમાં છે.',
  ),
  SafetyL10n.kycConsent: LocalizedMessage(
    english:
        'I agree to share my PAN and Aadhaar details with GemWorld for business verification.',
    hindi:
        'मैं व्यवसाय सत्यापन के लिए अपने PAN और आधार विवरण GemWorld के साथ साझा करने के लिए सहमत हूँ।',
    gujarati:
        'હું વ્યવસાય ચકાસણી માટે મારી PAN અને આધાર વિગતો GemWorld સાથે શેર કરવા સંમત છું.',
  ),
  SafetyL10n.kycConsentRequired: LocalizedMessage(
    english: 'Please agree to continue with seller verification.',
    hindi: 'विक्रेता सत्यापन जारी रखने के लिए कृपया सहमति दें।',
    gujarati: 'વિક્રેતા ચકાસણી ચાલુ રાખવા માટે કૃપા કરીને સંમતિ આપો.',
  ),
  SafetyL10n.someone: LocalizedMessage(
    english: 'this person',
    hindi: 'इस व्यक्ति',
    gujarati: 'આ વ્યક્તિ',
  ),
};
