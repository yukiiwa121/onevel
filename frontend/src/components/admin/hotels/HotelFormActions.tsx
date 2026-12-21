import type { HotelFormMode } from '../../../types/hotel'

type HotelFormActionsProps = {
    mode: HotelFormMode
    published: boolean
    isImageValidating: boolean
    isSubmitting: boolean
    onCancel: () => void
}

function HotelFormActions({
    mode,
    published,
    isImageValidating,
    isSubmitting,
    onCancel,
}: HotelFormActionsProps) {

    const isSubmitDisabled =
        isImageValidating || isSubmitting

    const actionLabel = mode === 'edit' ? '更新' : '登録'

    const submitLabel = isSubmitting
        ? `${actionLabel}処理中...`
        : isImageValidating
            ? '画像確認中...'
            : published
                ? `公開して${actionLabel}する`
                : `非公開で${actionLabel}する`

    return (
        <section className="rounded-xl bg-white
                            p-6 shadow-sm">

            <p className="mb-4 text-center
                          text-sm text-gray-600">
                入力内容を確認してから{actionLabel}してください。
            </p>

            <div className="flex flex-col-reverse
                            gap-3 sm:flex-row
                            sm:justify-center">

                {/* キャンセルボタン */}
                <button
                    type="button"
                    disabled={isSubmitting}
                    onClick={onCancel}
                    className="rounded-lg border
                               border-gray-300 bg-white
                               px-8 py-3 font-medium
                               text-gray-700
                               hover:bg-gray-50
                               disabled:cursor-not-allowed
                               disabled:opacity-50">
                    キャンセル
                </button>

                {/* 登録ボタン */}
                <button
                    type="submit"
                    disabled={isSubmitDisabled}
                    className="inline-flex items-center
                               justify-center gap-2
                               rounded-lg bg-green-700
                               px-10 py-3 font-medium
                               text-white
                               hover:bg-green-800
                               disabled:cursor-not-allowed
                               disabled:bg-gray-400">

                    {isSubmitDisabled && (
                        <span
                            aria-hidden="true"
                            className="h-4 w-4 animate-spin
                                       rounded-full border-2
                                       border-white/40
                                       border-t-white"
                        />
                    )}

                    {submitLabel}

                </button>

            </div>
        </section>
    )
}

export default HotelFormActions