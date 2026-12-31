import type { DogProfile } from '../../types/dogProfile'
import { calculateDogAge } from '../../utils/dogAge'
import DogProfilePhoto from './DogProfilePhoto'

type DogProfileDetailProps = {
    dogProfile: DogProfile
    onEdit: () => void
    onDelete: () => void
    isDeleting: boolean
}

// 生年月日を日本語表記に変換
function formatBirthday(birthday: string): string {
    const [year, month, day] = birthday
        .split('-')
        .map(Number)

    return `${year}年${month}月${day}日`
}

function DogProfileDetail({
    dogProfile,
    onEdit,
    onDelete,
    isDeleting,
}: DogProfileDetailProps) {
    const age = calculateDogAge(dogProfile.birthday)

    return (
        <section
            className="rounded-2xl border border-gray-200
                       bg-white p-5 shadow-sm sm:p-8"
            aria-label={`${dogProfile.name}のプロフィール`}
        >
            {/* 愛犬の基本情報 */}
            <div className="flex items-center gap-4 sm:gap-6">
                <DogProfilePhoto
                    name={dogProfile.name}
                    photoUrl={dogProfile.photo_url}
                    className="h-24 w-24 rounded-2xl
                               sm:h-36 sm:w-36"
                />

                <div className="min-w-0 flex-1 space-y-2">
                    <h2
                        className="break-all text-2xl
                                   font-bold text-green-800
                                   sm:text-3xl"
                    >
                        {dogProfile.name}
                    </h2>

                    <p className="break-words text-gray-600">
                        {dogProfile.dog_breed.name}
                    </p>

                    <p className="text-sm text-gray-700">
                        {age}
                    </p>

                    {/* 体重・性別 */}
                    <div className="flex flex-wrap items-center gap-2">
                        <span className="font-medium text-gray-800">
                            {dogProfile.weight !== null
                                ? `${dogProfile.weight} kg`
                                : '体重未登録'}
                        </span>

                        {dogProfile.gender === 'male' && (
                            <span
                                className="text-xl font-bold
                                           text-blue-600"
                                aria-label="オス"
                                role="img"
                            >
                                ♂
                            </span>
                        )}

                        {dogProfile.gender === 'female' && (
                            <span
                                className="text-xl font-bold
                                           text-pink-500"
                                aria-label="メス"
                                role="img"
                            >
                                ♀
                            </span>
                        )}
                    </div>
                </div>
            </div>

            {/* 生年月日 */}
            <dl
                className="mt-6 border-y border-gray-200
                           py-4"
            >
                <div
                    className="flex flex-wrap items-center
                               justify-between gap-2"
                >
                    <dt className="text-sm text-gray-600">
                        生年月日
                    </dt>

                    <dd className="font-medium text-gray-800">
                        {formatBirthday(dogProfile.birthday)}
                    </dd>
                </div>
            </dl>

            {/* 旅行メモ */}
            <div className="mt-6">
                <h3 className="mb-3 font-semibold text-green-800">
                    旅行メモ
                </h3>

                <div
                    className="min-h-20 whitespace-pre-wrap
                               break-words rounded-xl bg-green-50
                               p-4 text-sm leading-relaxed
                               text-gray-700"
                >
                    {dogProfile.travel_memo?.trim()
                        ? dogProfile.travel_memo
                        : '未登録'}
                </div>
            </div>

            {/* 旅行時の注意事項 */}
            <div className="mt-6">
                <h3 className="mb-3 font-semibold text-green-800">
                    旅行時の注意事項
                </h3>

                <div
                    className="min-h-20 whitespace-pre-wrap
                               break-words rounded-xl bg-green-50
                               p-4 text-sm leading-relaxed
                               text-gray-700"
                >
                    {dogProfile.travel_notes?.trim()
                        ? dogProfile.travel_notes
                        : '未登録'}
                </div>
            </div>

            {/* 編集・削除ボタン */}
            <div className="mt-8 flex flex-wrap gap-3">
                <button
                    type="button"
                    onClick={onEdit}
                    disabled={isDeleting}
                    className="flex-1 rounded-xl bg-green-700
                               px-4 py-3 text-sm font-semibold
                               text-white transition-colors
                               hover:bg-green-800
                               disabled:cursor-not-allowed
                               disabled:opacity-50"
                >
                    プロフィールを編集
                </button>

                <button
                    type="button"
                    onClick={onDelete}
                    disabled={isDeleting}
                    className="rounded-xl border border-red-500
                               px-5 py-3 text-sm font-semibold
                               text-red-600 transition-colors
                               hover:bg-red-50
                               disabled:cursor-not-allowed
                               disabled:opacity-50"
                >
                    {isDeleting ? '削除中...' : '削除'}
                </button>
            </div>
        </section>
    )
}

export default DogProfileDetail