import Foundation

struct RecallStrings {
    let isRtl: Bool
    let navLibrary: String
    let navImport: String
    let navProgress: String
    let navSettings: String
    let appSubtitle: String
    let onboardingHeadline1: String
    let onboardingHeadline2: String
    let onboardingHeadline3: String
    let onboardingBody: String
    let chipOffline: String
    let chipHaptics: String
    let chipRetries: String
    let btnImportForm: String
    let btnAlreadyHaveJson: String
    let onboardingFootnote: String
    let yourExams: String
    let continueWhereLeftOff: String
    let resume: String
    let missedOnly: String
    let allExams: String
    let noExamsTitle: String
    let noExamsBody: String
    let addFirstExam: String
    let noAttemptsYet: String
    let addAnExam: String
    let addAnExamSubtitle: String
    let fromGoogleForm: String
    let fromGoogleFormSub: String
    let noLinkBackup: String
    let backupChip: String
    let pasteQuestions: String
    let pasteQuestionsSub: String
    let fastestChip: String
    let copyAiPrompt: String
    let copyAiPromptSub: String
    let writeByHand: String
    let writeByHandSub: String
    let openJsonFile: String
    let pasteFormLinkTitle: String
    let pasteFormLinkSub: String
    let pasteBtn: String
    let yourEmailOptionalLabel: String
    let readQuestionsOnly: String
    let learningAnswers: String
    let safetyCheckTitle: String
    let safeToPractise: String
    let enterYourEmailTitle: String
    let cantAutoLearnTitle: String
    let sendOneAttempt: String
    let cancel: String
    let whatWeFound: String
    let addTheAnswers: String
    let howShouldIGetAnswers: String
    let learnItForMe: String
    let myAnswerKey: String
    let myResultsPage: String
    let typeThemMyself: String
    let checkThisForm: String
    let checkTheAnswers: String
    let setAnswer: String
    let saveExam: String
    let startQuiz: String
    let bestScore: String
    let stillMissed: String
    let recentAttempts: String
    let exportBtn: String
    let exportHtml: String
    let deleteBtn: String
    let multipleChoice: String
    let multiSelect: String
    let shortAnswer: String
    let onePoint: String
    let unscored: String
    let iDontKnow: String
    let checkBtn: String
    let nextQuestion: String
    let seeResults: String
    let correctBadge: String
    let whyLabel: String
    let wrongSavedNote: String
    let yourAnswerLabel: String
    let resultsTitle: String
    let personalBest: String
    let timeLabel: String
    let answeredLabel: String
    let missedLabel: String
    let practiceAgain: String
    let backToExam: String
    let youBox: String
    let whyQuestion: String
    let progressTitle: String
    let progressSubtitle: String
    let overallAccuracy: String
    let examsStat: String
    let attemptsStat: String
    let questionsStat: String
    let noRunsYet: String
    let goToLibrary: String
    let settingsTitle: String
    let hapticsTitle: String
    let hapticsSub: String
    let soundsTitle: String
    let soundsOnSub: String
    let soundsOffSub: String
    let showImmediatelyTitle: String
    let showImmediatelySub: String
    let lookSection: String
    let themeSystem: String
    let themeLight: String
    let themeDark: String
    let trueBlackTitle: String
    let trueBlackSub: String
    let trueBlackHint: String
    let languageTitle: String
    let followPhoneLanguage: String
    let savedOfflineSub: String
    let exportAll: String
    let clearBtn: String
    let clearDialogTitle: String
    let clearAllConfirm: String
    let settingsFooter1: String
    let settingsFooter2: String
    let anyLanguageTitle: String
    let anyLanguageSub: String
    let neverTranslatedNote: String
    let sortRecent: String
    let sortName: String
    let sortScore: String

    let submitJunkTitle: String
    let submitJunkSub: String
    let getExamAnswers: String
    let previewStepByStep: String
    let recentlyImported: String
    let extractingAnswers: String
    let attemptUsingYourEmail: String
    let attemptAsGuest: String
    let readyForm2JsonTitle: String
    let whatWillHappen: String
    let pasteAnswerKey: String
    let typeManually: String
    let review: String
    let lastAttempt: String
    let trueFalse: String
    let hintPrompt: String
    let showBtn: String
    let hideBtn: String
    let yoursBadge: String
    let hapticTip: String
    let byQuestionType: String
    let appLanguageLabel: String

    func questionsCount(_ n: Int) -> String {
        isRtl ? "\(n) سؤالاً" : "\(n) questions"
    }

    func toReview(_ n: Int) -> String {
        isRtl ? "\(n) للمراجعة" : "\(n) to review"
    }

    func missingAnswers(_ n: Int) -> String {
        isRtl ? "\(n) إجابات ناقصة" : "\(n) answers missing"
    }

    func stepOf(_ a: Int, _ b: Int) -> String {
        isRtl ? "الخطوة \(a) من \(b)" : "STEP \(a) OF \(b)"
    }

    func practiceMissedBtn(_ n: Int) -> String {
        isRtl ? "تدرّب على الـ \(n) أخطاء" : "Practice the \(n) I missed"
    }

    func reviewMissedBtn(_ n: Int) -> String {
        isRtl ? "راجع الـ \(n) أخطاء" : "Review the \(n) I missed"
    }

    func retryMissedBtn(_ n: Int) -> String {
        isRtl ? "أعد المحاولة على الـ \(n) فقط" : "Retry just those \(n)"
    }

    func missedTitle(_ n: Int) -> String {
        isRtl ? "الأخطاء · \(n)" : "Missed · \(n)"
    }

    func allFilter(_ n: Int) -> String {
        isRtl ? "الكل \(n)" : "All \(n)"
    }

    func practiceThese(_ n: Int) -> String {
        isRtl ? "تدرّب على هذه الـ \(n)" : "Practice these \(n)"
    }

    static func resolve(languageCode: String) -> RecallStrings {
        if languageCode == "ar" { return .arabic }
        if languageCode == "en" { return .english }
        let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
        return preferred.hasPrefix("ar") ? .arabic : .english
    }

    static let english = RecallStrings(
        isRtl: false,
        navLibrary: "Library",
        navImport: "Import",
        navProgress: "Progress",
        navSettings: "Settings",
        appSubtitle: "offline exam trainer",
        onboardingHeadline1: "Any exam.",
        onboardingHeadline2: "Offline.",
        onboardingHeadline3: "Forever.",
        onboardingBody: "Paste a practice Google Form. Recall answers it once, reads the answers off the results page, and keeps them offline so you can drill as long as you want.",
        chipOffline: "Works offline",
        chipHaptics: "Haptics",
        chipRetries: "Unlimited retries",
        btnImportForm: "Import a form",
        btnAlreadyHaveJson: "{ } I already have a JSON",
        onboardingFootnote: "One attempt per practice form, saved locally on your phone.",
        yourExams: "Your exams",
        continueWhereLeftOff: "CONTINUE WHERE YOU LEFT OFF",
        resume: "Resume",
        missedOnly: "Missed only",
        allExams: "All exams",
        noExamsTitle: "No exams yet",
        noExamsBody: "Import a Google Form, paste Q/A/X/W blocks, or open a JSON file to study offline.",
        addFirstExam: "Import your first exam",
        noAttemptsYet: "no attempts yet",
        addAnExam: "Add an exam",
        addAnExamSubtitle: "From a form, a paste, or your own typing.",
        fromGoogleForm: "From a Google Form link",
        fromGoogleFormSub: "Reads the questions, then learns the answers",
        noLinkBackup: "No link? Add them yourself",
        backupChip: "backup",
        pasteQuestions: "Paste your questions",
        pasteQuestionsSub: "Q, A, X, W blocks — paste as many as you want",
        fastestChip: "fastest",
        copyAiPrompt: "Copy the AI prompt",
        copyAiPromptSub: "Give it to an AI with your exam screenshots",
        writeByHand: "Write one by hand",
        writeByHandSub: "One question, one answer",
        openJsonFile: "Or open a .json file from this phone",
        pasteFormLinkTitle: "Paste the form link",
        pasteFormLinkSub: "Paste a public Google Forms link to fetch its questions and answers.",
        pasteBtn: "Paste",
        yourEmailOptionalLabel: "Your email (only if form collects email)",
        readQuestionsOnly: "Read questions only",
        learningAnswers: "Learning the answers",
        safetyCheckTitle: "Safety check",
        safeToPractise: "This form is safe\nto practise on",
        enterYourEmailTitle: "Enter your email\nto send one attempt",
        cantAutoLearnTitle: "This form can't be\nauto-learned",
        sendOneAttempt: "Send one attempt",
        cancel: "Cancel",
        whatWeFound: "What we found",
        addTheAnswers: "Add the answers",
        howShouldIGetAnswers: "How should I get\nthe answers?",
        learnItForMe: "Learn it for me",
        myAnswerKey: "My answer key",
        myResultsPage: "My own results page",
        typeThemMyself: "Type them in myself",
        checkThisForm: "Check this form",
        checkTheAnswers: "Check the answers",
        setAnswer: "Set answer",
        saveExam: "Save exam",
        startQuiz: "Start quiz",
        bestScore: "Best score",
        stillMissed: "Still missed",
        recentAttempts: "Recent attempts",
        exportBtn: "Export",
        exportHtml: "Export HTML",
        deleteBtn: "Delete",
        multipleChoice: "Multiple choice",
        multiSelect: "Multi select",
        shortAnswer: "Short answer",
        onePoint: "1 point",
        unscored: "Unscored",
        iDontKnow: "I don't know",
        checkBtn: "Check",
        nextQuestion: "Next question",
        seeResults: "See results",
        correctBadge: "CORRECT",
        whyLabel: "WHY",
        wrongSavedNote: "Wrong answers are saved to your missed list.",
        yourAnswerLabel: "Your answer",
        resultsTitle: "Results",
        personalBest: "PERSONAL BEST",
        timeLabel: "Time",
        answeredLabel: "Answered",
        missedLabel: "Missed",
        practiceAgain: "Practice again",
        backToExam: "Back to exam",
        youBox: "YOU",
        whyQuestion: "Why?",
        progressTitle: "Progress",
        progressSubtitle: "Your offline exam accuracy over time.",
        overallAccuracy: "OVERALL ACCURACY",
        examsStat: "Exams",
        attemptsStat: "Attempts",
        questionsStat: "Questions",
        noRunsYet: "No quiz runs yet",
        goToLibrary: "Go to Library",
        settingsTitle: "Settings",
        hapticsTitle: "Haptics",
        hapticsSub: "Tap on answer, buzz on a miss",
        soundsTitle: "Sounds",
        soundsOnSub: "On — short audio cues",
        soundsOffSub: "Off — silent in class",
        showImmediatelyTitle: "Show the answer right away",
        showImmediatelySub: "Otherwise at the end only",
        lookSection: "LOOK",
        themeSystem: "System",
        themeLight: "Light",
        themeDark: "Dark",
        trueBlackTitle: "True black",
        trueBlackSub: "Pure #000000 behind cards, for OLED",
        trueBlackHint: "Switch to Dark or System to enable OLED black",
        languageTitle: "Language",
        followPhoneLanguage: "Follow phone language",
        savedOfflineSub: "Saved on this phone, works offline",
        exportAll: "Export all",
        clearBtn: "Clear",
        clearDialogTitle: "Clear all saved exams?",
        clearAllConfirm: "Clear all",
        settingsFooter1: "Recall 1.0 · no account, no tracking",
        settingsFooter2: "Built for practice forms, not for tests",
        anyLanguageTitle: "Any language",
        anyLanguageSub: "Recall follows your phone. Or pick a language just for the app.",
        neverTranslatedNote: "Exam questions are never translated. They stay exactly as written, right to left included.",
        sortRecent: "Recent",
        sortName: "Name",
        sortScore: "Score",
        submitJunkTitle: "Submit one junk attempt",
        submitJunkSub: "Same Form2JSON flow: submits once to read View score answers.",
        getExamAnswers: "Get exam answers",
        previewStepByStep: "Preview questions step-by-step",
        recentlyImported: "Recently imported",
        extractingAnswers: "Extracting answers…",
        attemptUsingYourEmail: "Attempt 1 of 1 · using your email",
        attemptAsGuest: "Attempt 1 of 1 · submitted as Guest",
        readyForm2JsonTitle: "Ready to fetch\nwith Form2JSON logic",
        whatWillHappen: "WHAT WILL HAPPEN",
        pasteAnswerKey: "Paste the answer key",
        typeManually: "Type the answers in myself",
        review: "Review",
        lastAttempt: "Last attempt",
        trueFalse: "True / false",
        hintPrompt: "Stuck? A hint costs nothing but time.",
        showBtn: "Show",
        hideBtn: "Hide",
        yoursBadge: "YOURS",
        hapticTip: "A light tap picks the answer, a longer buzz when it's wrong.",
        byQuestionType: "BY QUESTION TYPE",
        appLanguageLabel: "APP LANGUAGE",
    )

    static let arabic = RecallStrings(
        isRtl: true,
        navLibrary: "المكتبة",
        navImport: "استيراد",
        navProgress: "التقدّم",
        navSettings: "الإعدادات",
        appSubtitle: "مدرّب امتحانات بلا إنترنت",
        onboardingHeadline1: "أي امتحان.",
        onboardingHeadline2: "بدون إنترنت.",
        onboardingHeadline3: "إلى الأبد.",
        onboardingBody: "الصق رابط نموذج Google للتدريب. Recall يحلّه مرة واحدة، يقرأ الإجابات من صفحة النتائج، ويحفظها على جهازك لتتدرّب بلا حدود.",
        chipOffline: "يعمل بلا إنترنت",
        chipHaptics: "اهتزاز",
        chipRetries: "محاولات بلا حد",
        btnImportForm: "استيراد نموذج",
        btnAlreadyHaveJson: "{ } عندي ملف JSON",
        onboardingFootnote: "محاولة واحدة لكل نموذج تدريبي، محفوظة محلياً على جهازك.",
        yourExams: "امتحاناتك",
        continueWhereLeftOff: "أكمل من حيث توقفت",
        resume: "متابعة",
        missedOnly: "الأخطاء فقط",
        allExams: "كل الامتحانات",
        noExamsTitle: "لا توجد امتحانات بعد",
        noExamsBody: "استورد رابط Google Form أو الصق كتل Q/A/X/W أو افتح ملف JSON للتدريب بلا إنترنت.",
        addFirstExam: "أضف أول امتحان",
        noAttemptsYet: "لا محاولات بعد",
        addAnExam: "أضف امتحاناً",
        addAnExamSubtitle: "من نموذج، أو لصق، أو كتابتك.",
        fromGoogleForm: "من رابط Google Form",
        fromGoogleFormSub: "يقرأ الأسئلة ثم يتعلّم الإجابات",
        noLinkBackup: "لا يوجد رابط؟ أضفها بنفسك",
        backupChip: "بديل",
        pasteQuestions: "الصق أسئلتك",
        pasteQuestionsSub: "كتل Q و A و X و W — الصق ما تريد",
        fastestChip: "الأسرع",
        copyAiPrompt: "انسخ وصفة الذكاء الاصطناعي",
        copyAiPromptSub: "أعطها لذكاء اصطناعي مع صور الامتحان",
        writeByHand: "اكتب سؤالاً بيدك",
        writeByHandSub: "سؤال واحد، إجابة واحدة",
        openJsonFile: "أو افتح ملف .json من هذا الجهاز",
        pasteFormLinkTitle: "الصق رابط النموذج",
        pasteFormLinkSub: "الصق رابط Google Form عام لجلب الأسئلة والإجابات.",
        pasteBtn: "لصق",
        yourEmailOptionalLabel: "بريدك الإلكتروني (فقط إذا طلبه النموذج)",
        readQuestionsOnly: "قراءة الأسئلة فقط",
        learningAnswers: "تعلّم الإجابات",
        safetyCheckTitle: "فحص الأمان",
        safeToPractise: "هذا النموذج آمن\nللتدريب عليه",
        enterYourEmailTitle: "أدخل بريدك\nلإرسال محاولة واحدة",
        cantAutoLearnTitle: "هذا النموذج لا يمكن\nتعلّمه تلقائياً",
        sendOneAttempt: "أرسل محاولة واحدة",
        cancel: "إلغاء",
        whatWeFound: "ما وجدناه",
        addTheAnswers: "أضف الإجابات",
        howShouldIGetAnswers: "كيف أحصل على\nالإجابات؟",
        learnItForMe: "تعلّمها لي",
        myAnswerKey: "مفتاح إجاباتي",
        myResultsPage: "صفحة نتائجي",
        typeThemMyself: "أكتبها بنفسي",
        checkThisForm: "افحص هذا النموذج",
        checkTheAnswers: "راجع الإجابات",
        setAnswer: "حدّد الإجابة",
        saveExam: "احفظ الامتحان",
        startQuiz: "ابدأ الاختبار",
        bestScore: "أفضل نتيجة",
        stillMissed: "ما زالت خاطئة",
        recentAttempts: "محاولات حديثة",
        exportBtn: "تصدير",
        exportHtml: "تصدير HTML",
        deleteBtn: "حذف",
        multipleChoice: "اختيار من متعدد",
        multiSelect: "اختيار أكثر من إجابة",
        shortAnswer: "إجابة قصيرة",
        onePoint: "نقطة واحدة",
        unscored: "بدون درجة",
        iDontKnow: "لا أعرف",
        checkBtn: "تحقّق",
        nextQuestion: "السؤال التالي",
        seeResults: "عرض النتائج",
        correctBadge: "الصحيحة",
        whyLabel: "لماذا",
        wrongSavedNote: "الإجابات الخاطئة تُحفظ في قائمة الأخطاء.",
        yourAnswerLabel: "إجابتك",
        resultsTitle: "النتائج",
        personalBest: "أفضل نتيجة",
        timeLabel: "الوقت",
        answeredLabel: "أُجيب",
        missedLabel: "أخطاء",
        practiceAgain: "تدرّب مجدداً",
        backToExam: "العودة للامتحان",
        youBox: "إجابتك",
        whyQuestion: "لماذا؟",
        progressTitle: "التقدّم",
        progressSubtitle: "دقّتك في الامتحانات بمرور الوقت.",
        overallAccuracy: "الدقة الإجمالية",
        examsStat: "امتحانات",
        attemptsStat: "محاولات",
        questionsStat: "أسئلة",
        noRunsYet: "لا توجد محاولات بعد",
        goToLibrary: "انتقل للمكتبة",
        settingsTitle: "الإعدادات",
        hapticsTitle: "اهتزاز",
        hapticsSub: "نقرة على الإجابة، اهتزاز عند الخطأ",
        soundsTitle: "الأصوات",
        soundsOnSub: "مفعّل — نغمات قصيرة",
        soundsOffSub: "مغلق — صامت في الصف",
        showImmediatelyTitle: "أظهر الإجابة فوراً",
        showImmediatelySub: "وإلا في النهاية فقط",
        lookSection: "المظهر",
        themeSystem: "النظام",
        themeLight: "فاتح",
        themeDark: "داكن",
        trueBlackTitle: "أسود كامل",
        trueBlackSub: "أسود نقي خلف البطاقات، لشاشات OLED",
        trueBlackHint: "انتقل إلى داكن أو النظام لتفعيل الأسود الكامل",
        languageTitle: "اللغة",
        followPhoneLanguage: "اتبع لغة الجهاز",
        savedOfflineSub: "محفوظة على هذا الجهاز، تعمل بلا إنترنت",
        exportAll: "صدّر الكل",
        clearBtn: "مسح",
        clearDialogTitle: "مسح جميع الامتحانات المحفوظة؟",
        clearAllConfirm: "مسح الكل",
        settingsFooter1: "Recall 1.0 · بلا حساب، بلا تتبع",
        settingsFooter2: "مبني لنماذج التدريب، لا للاختبارات",
        anyLanguageTitle: "أي لغة",
        anyLanguageSub: "Recall يتبع لغة جهازك، أو اختر لغة للتطبيق وحده.",
        neverTranslatedNote: "أسئلة الامتحان لا تُترجم أبداً. تبقى كما كُتبت تماماً، بما فيها الكتابة من اليمين لليسار.",
        sortRecent: "الأحدث",
        sortName: "الاسم",
        sortScore: "الدرجة",
        submitJunkTitle: "إرسال محاولة تجريبية واحدة",
        submitJunkSub: "بنفس طريقة Form2JSON: إرسال واحد لقراءة إجابات صفحة النتيجة.",
        getExamAnswers: "جلب إجابات الامتحان",
        previewStepByStep: "معاينة الأسئلة خطوة بخطوة",
        recentlyImported: "مستورد حديثاً",
        extractingAnswers: "جارٍ استخراج الإجابات…",
        attemptUsingYourEmail: "المحاولة 1 من 1 · باستخدام بريدك",
        attemptAsGuest: "المحاولة 1 من 1 · أُرسلت كضيف",
        readyForm2JsonTitle: "جاهز للجلب\nبطريقة Form2JSON",
        whatWillHappen: "ما سيحدث",
        pasteAnswerKey: "الصق مفتاح الإجابات",
        typeManually: "أكتب الإجابات بنفسي",
        review: "مراجعة",
        lastAttempt: "آخر محاولة",
        trueFalse: "صح / خطأ",
        hintPrompt: "تحتاج تلميحاً؟ التلميح مجاني لكنه يكلّف وقتاً.",
        showBtn: "أظهر",
        hideBtn: "إخفاء",
        yoursBadge: "إجابتك",
        hapticTip: "نقرة خفيفة تختار الإجابة، واهتزاز أطول عند الخطأ.",
        byQuestionType: "حسب نوع السؤال",
        appLanguageLabel: "لغة التطبيق",
    )
}
