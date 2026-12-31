import { useEffect, useRef, useState } from 'react'
import { Link, useNavigate, useParams } from 'react-router'
import Header from '../../components/common/Header'
import SpotForm from '../../components/admin/spots/SpotForm'
import SpotDeleteDialog from '../../components/admin/spots/SpotDeleteDialog'
import {
    getAdminSpot,
    deleteSpot,
    SpotApiError,
} from '../../api/spots'
import {
    getSpotMasterData,
    MasterApiError,
} from '../../api/masters'
import type { SpotDetail } from '../../types/spot'
import type { SpotMasterData } from '../../types/master'
import { useAuth } from '../../hooks/useAuth'

// URLから取得したスポットIDの検証
function parseSpotId(id: string | undefined): number | null {
    if (!id || !/^[1-9]\d*$/.test(id)) {
        return null
    }

    const spotId = Number(id)

    return Number.isSafeInteger(spotId) ? spotId : null
}

function SpotEditPage() {
    const { id } = useParams()
    const spotId = parseSpotId(id)

    return (
        <SpotEditContent
            key={id}
            spotId={spotId}
        />
    )
}

type SpotEditContentProps = {
    spotId: number | null
}

function SpotEditContent({ spotId }: SpotEditContentProps) {

    const { refreshUser } = useAuth()
    const navigate = useNavigate()

    const [spot, setSpot] = useState<SpotDetail | null>(null)

    const [masterData, setMasterData] =
        useState<SpotMasterData | null>(null)

    const [isLoading, setIsLoading] = useState(spotId !== null)
    const [errorMessage, setErrorMessage] = useState('')
    const [errorStatus, setErrorStatus] = useState<number | null>(null)
    const [retryCount, setRetryCount] = useState(0)
    // 削除処理の状態管理
    const [isDeleteDialogOpen, setIsDeleteDialogOpen] =
        useState(false)

    const [isDeleting, setIsDeleting] =
        useState(false)

    const [deleteErrorMessage, setDeleteErrorMessage] =
        useState('')

    const [isUpdating, setIsUpdating] =
        useState(false)

    const deletingRef = useRef(false)

    // スポット詳細情報・マスターデータの取得
    useEffect(() => {
        if (spotId === null) return

        const controller = new AbortController()

        async function loadSpotDetail(id: number) {
            try {
                const [spotResponse, masters] = await Promise.all([
                    getAdminSpot(id, controller.signal),
                    getSpotMasterData(controller.signal),
                ])

                if (controller.signal.aborted) return

                // 取得したスポットIDの確認
                if (spotResponse.spot.id !== id) {
                    throw new Error(
                        '取得したスポット情報が指定されたスポットIDと一致しません',
                    )
                }

                // 必要なマスターデータの確認
                if (
                    masters.prefectures.length === 0 ||
                    masters.spot_categories.length === 0
                ) {
                    throw new Error(
                        'スポット編集に必要なマスターデータが不足しています',
                    )
                }

                setSpot(spotResponse.spot)
                setMasterData(masters)

            } catch (error) {
                if (controller.signal.aborted) return

                setSpot(null)
                setMasterData(null)

                if (
                    error instanceof SpotApiError ||
                    error instanceof MasterApiError
                ) {
                    // マスター取得側の404は宿の不存在と区別する
                    setErrorStatus(
                        error instanceof MasterApiError &&
                        error.status === 404
                            ? null
                            : error.status,
                    )

                    if (error.status === 401) {
                        setErrorMessage(
                            'セッションの有効期限が切れた可能性があります',
                        )

                    } else if (error.status === 403) {
                        setErrorMessage(
                            'この操作を行う権限がありません',
                        )

                    } else if (
                        error instanceof SpotApiError &&
                        error.status === 404
                    ) {
                        setErrorMessage(
                            '指定された周辺スポットが見つかりませんでした',
                        )

                    } else {
                        setErrorMessage(error.message)
                    }

                } else {
                    setErrorStatus(null)

                    setErrorMessage(
                        error instanceof Error
                            ? error.message
                            : 'スポット編集情報の取得に失敗しました',
                    )
                }

            } finally {
                if (!controller.signal.aborted) {
                    setIsLoading(false)
                }
            }
        }

        void loadSpotDetail(spotId)

        return () => {
            controller.abort()
        }

    }, [spotId, retryCount])

    // スポット詳細情報の再取得
    function handleRetry() {
        if (spotId === null) return

        setIsLoading(true)
        setErrorMessage('')
        setErrorStatus(null)
        setSpot(null)
        setMasterData(null)
        setRetryCount((prev) => prev + 1)
    }

    // 認証状態の再確認
    async function handleAuthRetry() {
        await refreshUser()
    }
    // 削除確認ダイアログを開く
    function handleOpenDeleteDialog() {
        if (deletingRef.current || isUpdating) return

        setIsDeleteDialogOpen(true)
    }

    // 削除確認ダイアログを閉じる
    function handleCloseDeleteDialog() {
        if (deletingRef.current) return

        setIsDeleteDialogOpen(false)
    }
    // スポットの削除
    async function handleDelete() {
        if (
            !spot ||
            deletingRef.current ||
            isUpdating ||
            deleteErrorMessage
        ) {
            return
        }

        deletingRef.current = true
        setIsDeleting(true)

        try {
            await deleteSpot(spot.id)

            setIsDeleteDialogOpen(false)

            navigate('/admin/spots', {
                replace: true,
            })

        } catch (error) {
            if (error instanceof SpotApiError) {
                if (error.status === 401) {
                    setDeleteErrorMessage(
                        'セッションの有効期限が切れた可能性があります',
                    )

                } else if (error.status === 403) {
                    setDeleteErrorMessage(
                        'この操作を行う権限がありません',
                    )

                } else if (error.status === 404) {
                    setDeleteErrorMessage(
                        '指定された周辺スポットが見つかりませんでした',
                    )

                } else {
                    setDeleteErrorMessage(error.message)
                }

            } else {
                setDeleteErrorMessage(
                    error instanceof Error
                        ? error.message
                        : 'スポットの削除に失敗しました',
                )
            }

        } finally {
            deletingRef.current = false
            setIsDeleting(false)
        }
    }
    // 削除失敗後の登録状況確認
    function handleCheckDeleteStatus() {
        if (deletingRef.current || isUpdating) return

        setIsDeleteDialogOpen(false)
        setDeleteErrorMessage('')

        handleRetry()
    }

    const isUnauthorized = errorStatus === 401
    const isForbidden = errorStatus === 403
    const isNotFound = errorStatus === 404

    // 編集フォームの表示条件
    const canShowForm =
        spotId !== null &&
        !isLoading &&
        !errorMessage &&
        spot !== null &&
        masterData !== null

    return (
        <div className="flex min-h-svh flex-col bg-onevel-cream">
            <Header />

            <main className="mx-auto w-full max-w-5xl flex-1
                             px-4 py-8 sm:px-6 lg:px-8 lg:py-12">

                {/* パンくずリスト */}
                <nav
                    aria-label="パンくずリスト"
                    className="mb-6 flex flex-wrap items-center
                               gap-2 text-sm text-gray-600">

                    <Link
                        to="/admin/dashboard"
                        className="text-green-700 hover:underline">
                        管理者ダッシュボード
                    </Link>

                    <span aria-hidden="true">/</span>

                    <Link
                        to="/admin/spots"
                        className="text-green-700 hover:underline">
                        周辺スポット一覧
                    </Link>

                    <span aria-hidden="true">/</span>

                    <span aria-current="page">
                        スポット編集
                    </span>
                </nav>

                {/* ページタイトル */}
                <div className="mb-8">
                    <h1 className="mb-2 text-2xl font-bold
                                   text-green-800 sm:text-3xl">
                        周辺スポットの編集
                    </h1>

                    <p className="text-sm text-gray-600 sm:text-base">
                        登録済みの周辺スポットの情報を編集できます。
                    </p>
                </div>

                {/* 不正なスポットID */}
                {spotId === null && (
                    <section className="rounded-xl border border-red-200
                                        bg-red-50 p-6">

                        <p role="alert" className="text-red-700">
                            スポットIDが不正です。
                        </p>
                    </section>
                )}

                {/* スポット詳細情報の読み込み */}
                {isLoading && (
                    <section
                        role="status"
                        className="rounded-xl bg-white p-6 shadow-sm">

                        <p className="text-center text-gray-600">
                            スポット情報を取得しています...
                        </p>
                    </section>
                )}

                {/* エラー表示 */}
                {!isLoading && errorMessage && (
                    <section className="rounded-xl border border-red-200
                                        bg-red-50 p-6">

                        <h2 className="mb-2 font-bold text-red-800">
                            データの取得に失敗しました
                        </h2>

                        <p
                            role="alert"
                            className="mb-4 text-sm text-red-700">
                            {errorMessage}
                        </p>

                        {isUnauthorized && (
                            <button
                                type="button"
                                onClick={handleAuthRetry}
                                className="rounded-lg bg-green-700
                                        px-6 py-3 font-medium text-white
                                        hover:bg-green-800">
                                認証状態を確認する
                            </button>
                        )}

                        {!isUnauthorized &&
                        !isForbidden &&
                        !isNotFound && (
                            <button
                                type="button"
                                onClick={handleRetry}
                                className="rounded-lg bg-green-700
                                        px-6 py-3 font-medium text-white
                                        hover:bg-green-800">
                                再取得する
                            </button>
                        )}
                    </section>
                )}

                {/* スポット編集フォーム */}
                {canShowForm && spot && masterData && (
                    <div className="space-y-6">

                        {/* 編集対象のスポット情報 */}
                        <section className="rounded-xl bg-white p-6 shadow-sm">

                            <p className="mb-2 text-sm text-gray-500">
                                スポットID：{spot.id}
                            </p>

                            <h2 className="break-words text-xl
                                        font-bold text-green-800">
                                {spot.name}
                            </h2>

                            <p className="mt-2 text-sm text-gray-600">
                                現在の公開状態：
                                <span className={
                                    spot.published
                                        ? 'font-medium text-green-700'
                                        : 'font-medium text-gray-600'
                                }>
                                    {spot.published ? '公開中' : '非公開'}
                                </span>
                            </p>
                        </section>

                        {/* 共通フォーム */}
                        <SpotForm
                            key={spot.id}
                            masterData={masterData}
                            mode="edit"
                            spot={spot}
                            disabled={isDeleteDialogOpen || isDeleting}
                            onSubmittingChange={setIsUpdating}
                        />
                        {/* スポットの削除 */}
                        <section
                            aria-labelledby="spot-delete-section-heading"
                            className="rounded-xl border border-red-200
                                    bg-white p-6 shadow-sm"
                        >
                            <h2
                                id="spot-delete-section-heading"
                                className="mb-3 text-lg font-bold text-red-800"
                            >
                                スポットの削除
                            </h2>

                            <p className="mb-4 text-sm text-gray-600">
                                削除したスポットは復元できません。
                                関連する宿からも表示されなくなります。
                                宿自体は削除されません。
                            </p>

                            <div className="flex justify-end">
                                <button
                                    type="button"
                                    onClick={handleOpenDeleteDialog}
                                    disabled={isUpdating || isDeleting}
                                    className="rounded-lg bg-red-700
                                            px-6 py-3 font-medium text-white
                                            hover:bg-red-800
                                            disabled:cursor-not-allowed
                                            disabled:opacity-50"
                                >
                                    スポットを削除する
                                </button>
                            </div>
                        </section>

                        <SpotDeleteDialog
                            isOpen={isDeleteDialogOpen}
                            spotId={spot.id}
                            spotName={spot.name}
                            isDeleting={isDeleting}
                            errorMessage={deleteErrorMessage}
                            onClose={handleCloseDeleteDialog}
                            onDelete={handleDelete}
                            onCheckStatus={handleCheckDeleteStatus}
                        />
                    </div>
                )}

                {/* 戻るボタン */}
                {!canShowForm && (
                    <div className="mt-8 text-center">
                        <Link
                            to="/admin/spots"
                            className="inline-flex rounded-lg border
                                    border-green-700 bg-white px-6 py-3
                                    font-medium text-green-700
                                    hover:bg-green-50"
                        >
                            周辺スポット一覧へ戻る
                        </Link>
                    </div>
                )}

            </main>
        </div>
    )
}

export default SpotEditPage
