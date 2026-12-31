import { useEffect, useState } from 'react'
import Header from '../components/common/Header'
import DogProfileCard from '../components/dogProfiles/DogProfileCard'
import DogProfileDetail from '../components/dogProfiles/DogProfileDetail'
import {
    getDogProfiles,
    DogProfileApiError,
} from '../api/dogProfiles'
import type { DogProfile } from '../types/dogProfile'

const MAX_DOGS = 3

function DogProfilesPage() {
    const [dogProfiles, setDogProfiles] =
        useState<DogProfile[]>([])

    const [selectedId, setSelectedId] =
        useState<number | null>(null)

    const [isLoading, setIsLoading] =
        useState(true)

    const [errorMessage, setErrorMessage] =
        useState('')

    const [retryCount, setRetryCount] =
        useState(0)

    // 愛犬プロフィール一覧取得
    useEffect(() => {
        const controller = new AbortController()

        async function fetchDogProfiles() {
            setIsLoading(true)
            setErrorMessage('')

            try {
                const profiles = await getDogProfiles(
                    controller.signal,
                )

                if (controller.signal.aborted) {
                    return
                }

                setDogProfiles(profiles)

                // 選択中の愛犬を維持
                setSelectedId((previousId) => {
                    const exists = profiles.some(
                        (profile) =>
                            profile.id === previousId,
                    )

                    return exists
                        ? previousId
                        : profiles[0]?.id ?? null
                })
            } catch (error) {
                if (controller.signal.aborted) {
                    return
                }

                setDogProfiles([])
                setSelectedId(null)

                if (error instanceof DogProfileApiError) {
                    setErrorMessage(error.message)
                } else {
                    setErrorMessage(
                        '愛犬プロフィールの取得に失敗しました',
                    )
                }
            } finally {
                if (!controller.signal.aborted) {
                    setIsLoading(false)
                }
            }
        }

        void fetchDogProfiles()

        return () => controller.abort()
    }, [retryCount])

    // 選択中の愛犬
    const selectedDogProfile =
        dogProfiles.find(
            (profile) => profile.id === selectedId,
        ) ?? null

    // 新規登録可能か判定
    const canAddDog =
        dogProfiles.length < MAX_DOGS

    // 愛犬切り替え
    function handleSelectDog(id: number) {
        setSelectedId(id)
    }

    // 一覧取得の再試行
    function handleRetry() {
        setRetryCount((previous) => previous + 1)
    }

    return (
        <div className="min-h-screen bg-green-50">
            <Header />

            <main
                className="mx-auto max-w-5xl
                           px-4 pb-16 pt-28 sm:px-6"
            >
                {/* ページタイトル */}
                <div className="mb-8">
                    <h1
                        className="text-2xl font-bold
                                   text-green-800 sm:text-3xl"
                    >
                        愛犬プロフィール
                    </h1>

                    <p
                        className="mt-2 text-sm
                                   leading-relaxed text-gray-600"
                    >
                        愛犬の情報や旅行メモを管理できます。
                    </p>
                </div>

                {/* ローディング */}
                {isLoading ? (
                    <div
                        className="flex min-h-60
                                   flex-col items-center
                                   justify-center gap-4"
                        role="status"
                        aria-live="polite"
                    >
                        <div
                            className="h-10 w-10 animate-spin
                                       rounded-full border-4
                                       border-green-200
                                       border-t-green-700"
                            aria-hidden="true"
                        />

                        <p className="text-sm text-gray-600">
                            愛犬プロフィールを読み込み中...
                        </p>
                    </div>
                ) : errorMessage ? (
                    /* APIエラー */
                    <div
                        className="rounded-2xl border
                                   border-red-200 bg-white
                                   p-6 text-center"
                        role="alert"
                    >
                        <p className="text-sm text-red-600">
                            {errorMessage}
                        </p>

                        <button
                            type="button"
                            onClick={handleRetry}
                            className="mt-4 rounded-xl
                                       bg-green-700 px-6 py-3
                                       text-sm font-semibold
                                       text-white
                                       hover:bg-green-800"
                        >
                            再読み込み
                        </button>
                    </div>
                ) : (
                    <>
                        {/* 登録状況 */}
                        <div
                            className="mb-4 flex flex-wrap
                                       items-center
                                       justify-between gap-2"
                        >
                            <h2
                                className="text-lg font-semibold
                                           text-green-800"
                            >
                                登録した愛犬
                            </h2>

                            <span
                                className="text-sm font-medium
                                           text-green-700"
                            >
                                {dogProfiles.length} / {MAX_DOGS}頭
                            </span>
                        </div>

                        {/* 愛犬切り替えカード */}
                        <div
                            className="grid grid-cols-2
                                       gap-3 sm:grid-cols-3
                                       sm:gap-4"
                        >
                            {dogProfiles.map((profile) => (
                                <DogProfileCard
                                    key={profile.id}
                                    dogProfile={profile}
                                    isSelected={
                                        profile.id === selectedId
                                    }
                                    onSelect={handleSelectDog}
                                />
                            ))}

                            {/* 愛犬追加カード */}
                            {canAddDog && (
                                <button
                                    type="button"
                                    disabled
                                    className="flex min-h-44
                                               flex-col items-center
                                               justify-center gap-3
                                               rounded-2xl border-2
                                               border-dashed
                                               border-green-300
                                               bg-white p-4
                                               text-green-700
                                               disabled:cursor-not-allowed
                                               disabled:opacity-60"
                                >
                                    <svg
                                        viewBox="0 0 24 24"
                                        fill="none"
                                        stroke="currentColor"
                                        strokeWidth="1.5"
                                        className="h-10 w-10"
                                        aria-hidden="true"
                                    >
                                        <circle
                                            cx="12"
                                            cy="12"
                                            r="9"
                                        />

                                        <path
                                            d="M12 8v8M8 12h8"
                                            strokeLinecap="round"
                                        />
                                    </svg>

                                    <span
                                        className="text-sm
                                                   font-semibold"
                                    >
                                        愛犬を追加
                                    </span>
                                </button>
                            )}
                        </div>

                        {/* 選択中の愛犬の詳細 */}
                        <div className="mt-8">
                            {selectedDogProfile ? (
                                <DogProfileDetail
                                    key={selectedDogProfile.id}
                                    dogProfile={selectedDogProfile}
                                    onEdit={() => {}}
                                    onDelete={() => {}}
                                    isDeleting={false}
                                />
                            ) : (
                                /* 愛犬未登録 */
                                <div
                                    className="rounded-2xl
                                               border border-gray-200
                                               bg-white p-8
                                               text-center"
                                >
                                    <img
                                        src="/images/onevel-icon.webp"
                                        alt=""
                                        className="mx-auto h-28
                                                   w-28 object-contain"
                                    />

                                    <h2
                                        className="mt-4 text-lg
                                                   font-semibold
                                                   text-green-800"
                                    >
                                        愛犬を登録しましょう
                                    </h2>

                                    <p
                                        className="mt-3 text-sm
                                                   leading-relaxed
                                                   text-gray-600"
                                    >
                                        愛犬の名前や犬種、
                                        旅行メモなどを登録できます。
                                    </p>

                                    <p
                                        className="mt-2 text-sm
                                                   text-gray-600"
                                    >
                                        最大3頭まで登録できます。
                                    </p>
                                </div>
                            )}
                        </div>
                    </>
                )}
            </main>
        </div>
    )
}

export default DogProfilesPage