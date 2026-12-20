import type { HotelFormErrors } from '../../../types/hotel'
import FieldError from './FieldError'

type PublishSectionProps = {
    published: boolean
    onChange: (published: boolean) => void
    errors: HotelFormErrors
}

function PublishSection({
    published,
    onChange,
    errors,
}: PublishSectionProps) {
    const publishErrors = errors['hotel.published']

    const hasPublishError =
        (publishErrors?.length ?? 0) > 0

    const publishErrorId = 'hotel-published-error'

    return (
        <section
            aria-labelledby="publish-heading"
            className="rounded-xl bg-white p-6 shadow-sm">

            <h2
                id="publish-heading"
                className="mb-4 border-b border-gray-200
                           pb-4 text-xl font-bold text-green-800">
                公開設定
            </h2>

            <p className="mb-4 text-sm text-gray-600">
                宿泊施設を一般利用者に公開するか
                設定してください。
            </p>

            <label
                className={`flex cursor-pointer items-start
                            gap-3 rounded-lg border p-4
                            ${
                                published
                                    ? 'border-green-300 bg-green-50'
                                    : 'border-gray-200 bg-white'
                            }`}>

                <input
                    id="hotel-published"
                    type="checkbox"
                    checked={published}
                    onChange={(event) =>
                        onChange(event.target.checked)
                    }
                    className="h-5 w-5 accent-green-600 
                               sheme-light cursor-pointer"
                    aria-invalid={hasPublishError}
                    aria-describedby={
                        hasPublishError
                        ? publishErrorId
                        : undefined
                    }
                />

                <div>
                    <span className="font-medium text-gray-800">
                        この宿を公開する
                    </span>

                    <p className="mt-1 text-sm text-gray-600">
                        一般利用者の宿検索の対象になります。
                    </p>
                </div>

            </label>

            <div className="mt-4 flex items-center
                            justify-between gap-2">

                <span className="text-sm text-gray-600">
                    登録時の公開状態
                </span>

                <span
                    aria-live="polite"
                    className={`text-sm font-medium ${
                        published
                            ? 'text-green-700'
                            : 'text-gray-500'
                    }`}>
                    {published ? '公開' : '非公開'}
                </span>

            </div>

            {published ? (
                <div className="mt-4 rounded-lg
                                border border-green-200
                                bg-green-50 p-4">

                    <h3 className="mb-2 text-sm font-bold
                                   text-green-800">
                        公開に必要な条件
                    </h3>

                    {published && hasPublishError && (
                        <div className="mt-4 rounded-lg border
                                        border-red-200 bg-red-50 p-4">

                            <p className="text-sm font-medium
                                        text-red-700">
                                公開条件を満たしていません
                            </p>

                            <FieldError
                                id={publishErrorId}
                                messages={publishErrors}
                            />

                        </div>
                    )}

                    <ul className="list-disc space-y-1
                                   pl-5 text-sm text-green-800">

                        <li>
                            宿画像が1枚以上登録されていること
                        </li>

                        <li>
                            受け入れ可能な犬種が存在すること
                        </li>

                    </ul>
                </div>
            ) : (
                <p className="mt-4 rounded-lg bg-gray-50
                              p-4 text-sm text-gray-600">
                    非公開で登録した宿は、
                    一般利用者の検索結果には表示されません。
                </p>
            )}

        </section>
    )
}

export default PublishSection