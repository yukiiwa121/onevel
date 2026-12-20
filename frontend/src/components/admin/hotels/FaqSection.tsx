import type {
    HotelFaqFormData,
    HotelFormErrors,
} from '../../../types/hotel'
import FieldError from './FieldError'

type FaqSectionProps = {
    faqs: HotelFaqFormData[]
    onChange: (faqs: HotelFaqFormData[]) => void
    errors: HotelFormErrors
}

const labelClassName =
    'mb-2 block text-sm font-medium text-gray-700'

function FaqSection({
    faqs,
    onChange,
    errors,
}: FaqSectionProps) {

    // FAQを追加
    function addFaq() {
        onChange([
            ...faqs,
            {
                client_id: crypto.randomUUID(),
                question: '',
                answer: '',
                sort_order: faqs.length + 1,
            },
        ])
    }

    // FAQを削除
    function removeFaq(clientId: string) {
        const remainingFaqs = faqs
            .filter((faq) => faq.client_id !== clientId)
            .map((faq, index) => ({
                ...faq,
                sort_order: index + 1,
            }))

        onChange(remainingFaqs)
    }

    // 質問・回答を更新
    function updateFaq(
        clientId: string,
        field: 'question' | 'answer',
        value: string,
    ) {
        onChange(
            faqs.map((faq) =>
                faq.client_id === clientId
                    ? {
                        ...faq,
                        [field]: value,
                    }
                    : faq,
            ),
        )
    }
    function getInputClassName(
        hasError: boolean,
    ): string {
        const baseClassName =
            'w-full rounded-lg border bg-white ' +
            'px-4 py-3 text-gray-800 focus:outline-none ' +
            'focus:ring-1 '

        if (hasError) {
            return (
                baseClassName +
                'border-red-500 focus:border-red-600 ' +
                'focus:ring-red-600'
            )
        }

        return (
            baseClassName +
            'border-gray-300 focus:border-green-600 ' +
            'focus:ring-green-600'
        )
    }

    return (
        <section
            aria-labelledby="faq-heading"
            className="rounded-xl bg-white p-6 shadow-sm">

            <h2
                id="faq-heading"
                className="mb-4 border-b border-gray-200
                           pb-4 text-xl font-bold text-green-800">
                よくある質問（FAQ）
            </h2>

            <p className="mb-4 text-sm text-gray-600">
                宿泊者からよく寄せられる質問と回答を
                登録してください。
            </p>

            <div className="mb-4 flex items-center
                            justify-between gap-2">

                <span className="text-sm text-gray-500">
                    任意入力
                </span>

                <span
                    aria-live="polite"
                    className="text-sm font-medium text-green-700">
                    {faqs.length}件 登録中
                </span>

            </div>

            <div className="space-y-4">

                {faqs.length === 0 && (
                    <p className="rounded-lg bg-gray-50
                                  p-4 text-center text-sm
                                  text-gray-500">
                        FAQはまだ登録されていません。
                    </p>
                )}

                {faqs.map((faq, index) => {
                    const errorPrefix =
                        `hotel.hotel_faqs.${index}`

                    const questionErrors =
                        errors[`${errorPrefix}.question`]

                    const answerErrors =
                        errors[`${errorPrefix}.answer`]

                    const hasQuestionError =
                        (questionErrors?.length ?? 0) > 0

                    const hasAnswerError =
                        (answerErrors?.length ?? 0) > 0

                    const questionErrorId =
                        `faq-question-${faq.client_id}-error`

                    const answerErrorId =
                        `faq-answer-${faq.client_id}-error`

                    return (
                        <div
                        key={faq.client_id}
                        id={`faq-card-${faq.client_id}`}
                        tabIndex={-1}
                        className="rounded-lg border
                                   border-gray-200 p-4">

                        {/* FAQ番号・削除ボタン */}
                        <div className="mb-4 flex items-center
                                        justify-between gap-2">

                            <h3 className="font-bold
                                           text-green-800">
                                FAQ {index + 1}
                            </h3>

                            <button
                                type="button"
                                onClick={() =>
                                    removeFaq(faq.client_id)
                                }
                                aria-label={`FAQ ${index + 1}を削除`}
                                className="rounded-md px-3 py-2
                                           text-sm text-red-600
                                           hover:bg-red-50">
                                削除
                            </button>

                        </div>

                        <div className="space-y-4">

                            {/* 質問 */}
                            <div>
                                <label
                                    htmlFor={`faq-question-${faq.client_id}`}
                                    className={labelClassName}>
                                    質問

                                    <span className="ml-2 text-xs
                                                     text-red-600">
                                        必須
                                    </span>
                                </label>

                                <input
                                    id={`faq-question-${faq.client_id}`}
                                    type="text"
                                    required
                                    value={faq.question}
                                    onChange={(event) =>
                                        updateFaq(
                                            faq.client_id,
                                            'question',
                                            event.target.value,
                                        )
                                    }
                                    placeholder="愛犬と一緒に食事はできますか？"
                                    className={getInputClassName(hasQuestionError)}
                                    aria-invalid={hasQuestionError}
                                    aria-describedby={
                                        hasQuestionError
                                            ? questionErrorId
                                            : undefined
                                    }
                                />
                                <FieldError
                                    id={questionErrorId}
                                    messages={questionErrors}/>
                            </div>

                            {/* 回答 */}
                            <div>
                                <label
                                    htmlFor={`faq-answer-${faq.client_id}`}
                                    className={labelClassName}>
                                    回答

                                    <span className="ml-2 text-xs
                                                     text-red-600">
                                        必須
                                    </span>
                                </label>

                                <textarea
                                    id={`faq-answer-${faq.client_id}`}
                                    required
                                    rows={4}
                                    value={faq.answer}
                                    onChange={(event) =>
                                        updateFaq(
                                            faq.client_id,
                                            'answer',
                                            event.target.value,
                                        )
                                    }
                                    placeholder="レストランでは愛犬と一緒にお食事をお楽しみいただけます。"
                                    className={getInputClassName(hasAnswerError)}
                                    aria-invalid={hasAnswerError}
                                    aria-describedby={
                                        hasAnswerError
                                            ? answerErrorId
                                            : undefined
                                    }
                                />
                                <FieldError
                                    id={answerErrorId}
                                    messages={answerErrors}/>
                            </div>

                        </div>
                    </div>
                        )
                    })}

                {/* FAQ追加ボタン */}
                <button
                    type="button"
                    onClick={addFaq}
                    className="w-full rounded-lg border
                               border-dashed border-green-600
                               px-4 py-3 font-medium
                               text-green-700
                               hover:bg-green-50">
                    + FAQを追加する
                </button>

            </div>
        </section>
    )
}

export default FaqSection