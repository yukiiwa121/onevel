import { useEffect, useRef, useState } from 'react'
import Header from '../components/common/Header'
import DogProfileCard from '../components/dogProfiles/DogProfileCard'
import DogProfileDetail from '../components/dogProfiles/DogProfileDetail'
import DogProfileForm from '../components/dogProfiles/DogProfileForm'
import {
    getDogProfiles,
    createDogProfile,
    updateDogProfile,
    deleteDogProfile,
    DogProfileApiError,
} from '../api/dogProfiles'
import type { DogProfile, DogProfileFormData, } from '../types/dogProfile'

const MAX_DOGS = 3

type ViewMode = 'detail' | 'create' | 'edit'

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
    
    const [viewMode, setViewMode] =
        useState<ViewMode>('detail')
    
    const [successMessage, setSuccessMessage] =
        useState('')

    // 削除処理関連
    const [isDeleting, setIsDeleting] =
        useState(false)

    const [deleteErrorMessage, setDeleteErrorMessage] =
        useState('')

    const deletingRef = useRef(false)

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
       if (viewMode !== 'detail' ||
           deletingRef.current
       ) {
        return
       } 
       setSelectedId(id)
       setSuccessMessage('')
       setDeleteErrorMessage('')
    }

    // 一覧取得の再試行
    function handleRetry() {
        setRetryCount((previous) => previous + 1)
    }

    // 新規登録フォーム表示
    function handleCreateDog() {
        if (!canAddDog || viewMode !== 'detail' || deletingRef.current) {
            return
        }
        setSuccessMessage('')
        setDeleteErrorMessage('')
        setViewMode('create')
    }

    // 編集フォーム表示
    function handleEditDog() {
        if (!selectedDogProfile || viewMode !== 'detail' || deletingRef.current) {
            return
        }

        setSuccessMessage('')
        setDeleteErrorMessage('')
        setViewMode('edit')
    }

    //フォームのキャンセル
    function handleCancelForm() {
        setViewMode('detail')
    }

    // 愛犬プロフィール保存
    async function handleSaveDog(
        data: DogProfileFormData,
    ): Promise<void> {
        if (viewMode === 'create' && !canAddDog) {
            throw new Error(
                '愛犬プロフィールは最大3頭まで登録できます',
            )
        }

        if (viewMode === 'edit' && !selectedDogProfile) {
            throw new Error(
                '編集対象の愛犬が見つかりません',
            )
        }

        const response =
            viewMode === 'edit' && selectedDogProfile
                ? await updateDogProfile(
                    selectedDogProfile.id,
                    data,
                )
                : await createDogProfile(data)

        const savedProfile = response.dog_profile

        // 写真変更時は新しい画像URLで再取得
        const updatedProfile: DogProfile = {
            ...savedProfile,
            photo_url:
                savedProfile.photo_url && data.photo
                    ? `${savedProfile.photo_url}?v=${Date.now()}`
                    : savedProfile.photo_url,
        }

        setDogProfiles((previous) => {
            const exists = previous.some(
                (profile) =>
                    profile.id === updatedProfile.id,
            )

            if (exists) {
                return previous.map((profile) =>
                    profile.id === updatedProfile.id
                        ? updatedProfile
                        : profile,
                )
            }

            return [...previous, updatedProfile]
        })

        setSelectedId(updatedProfile.id)
        setSuccessMessage(response.message)
        setViewMode('detail')
    }

    // 愛犬プロフィール削除
    async function handleDeleteDog(): Promise<void> {
        if (
            !selectedDogProfile ||
            viewMode !== 'detail' ||
            deletingRef.current
        ) {
            return
        }

        const targetDog = selectedDogProfile

        // 削除確認
        const confirmed = window.confirm(
            `${targetDog.name}のプロフィールを削除しますか？\n\n` +
            '登録した写真や旅行メモも削除されます。\n' +
            'この操作は取り消せません。',
        )

        if (!confirmed) {
            return
        }

        deletingRef.current = true
        setIsDeleting(true)
        setSuccessMessage('')
        setDeleteErrorMessage('')

        try {
            // 削除API実行
            const response =
                await deleteDogProfile(targetDog.id)

            // 削除した愛犬を一覧から除外
            const remainingProfiles =
                dogProfiles.filter(
                    (profile) =>
                        profile.id !== targetDog.id,
                )

            setDogProfiles(remainingProfiles)

            // 残っている先頭の愛犬を選択
            setSelectedId(
                remainingProfiles[0]?.id ?? null,
            )

            setSuccessMessage(response.message)
        } catch (error) {
            if (error instanceof DogProfileApiError) {
                setDeleteErrorMessage(error.message)
            } else {
                setDeleteErrorMessage(
                    '愛犬プロフィールの削除に失敗しました',
                )
            }
        } finally {
            deletingRef.current = false
            setIsDeleting(false)
        }
    }

    return (
        <div className="min-h-screen bg-onevel-cream">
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

                {/* 保存成功メッセージ */}
                {successMessage && (
                    <div
                        role="status"
                        className="mb-6 rounded-xl border
                                border-green-200 bg-white
                                p-4 text-sm font-medium
                                text-green-700"
                    >
                        {successMessage}
                    </div>
                )}

                {/* 削除エラーメッセージ */}
                {deleteErrorMessage && (
                    <div
                        role="alert"
                        className="mb-6 rounded-xl border
                                border-red-200 bg-red-50
                                p-4 text-sm text-red-600"
                    >
                        {deleteErrorMessage}
                    </div>
                )}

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
                        <fieldset
                            disabled={viewMode !== 'detail' || isDeleting}
                            className="grid min-w-0 grid-cols-2
                                       gap-3 sm:grid-cols-3
                                       sm:gap-4 disabled:opacity-60"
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
                                    onClick={handleCreateDog}
                                    disabled={viewMode !== 'detail' || isDeleting}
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
                        </fieldset>

                        {/* 愛犬の詳細・新規登録・編集フォーム */}
                        <div className="mt-8">
                            {viewMode === 'create' ? (
                                <DogProfileForm
                                    key="create"
                                    dogProfile={null}
                                    onSubmit={handleSaveDog}
                                    onCancel={handleCancelForm}
                                />
                            ) : viewMode === 'edit' && selectedDogProfile ? ( 
                                <DogProfileForm
                                    key={`edit-${selectedDogProfile.id}`}
                                    dogProfile={selectedDogProfile}
                                    onSubmit={handleSaveDog}
                                    onCancel={handleCancelForm}
                                />
                            ): selectedDogProfile ?(
                                <DogProfileDetail
                                    key={selectedDogProfile.id}
                                    dogProfile={selectedDogProfile}
                                    onEdit={handleEditDog}
                                    onDelete={handleDeleteDog}
                                    isDeleting={isDeleting}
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