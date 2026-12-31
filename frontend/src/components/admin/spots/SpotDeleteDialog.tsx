import { useEffect, useRef } from 'react'

type SpotDeleteDialogProps = {
    isOpen: boolean
    spotId: number
    spotName: string
    isDeleting: boolean
    errorMessage: string
    onClose: () => void
    onDelete: () => Promise<void>
    onCheckStatus: () => void
}

function SpotDeleteDialog({
    isOpen,
    spotId,
    spotName,
    isDeleting,
    errorMessage,
    onClose,
    onDelete,
    onCheckStatus,
}: SpotDeleteDialogProps) {
    const dialogRef = useRef<HTMLDialogElement>(null)
    const cancelButtonRef = useRef<HTMLButtonElement>(null)

    // モーダルの開閉と背景スクロールの制御
    useEffect(() => {
        const dialog = dialogRef.current

        if (!dialog || !isOpen) return

        const previousOverflow = document.body.style.overflow

        if (!dialog.open) {
            dialog.showModal()
        }

        document.body.style.overflow = 'hidden'

        // 誤操作防止のためキャンセルボタンにフォーカス
        cancelButtonRef.current?.focus()

        return () => {
            if (dialog.open) {
                dialog.close()
            }

            document.body.style.overflow = previousOverflow
        }
    }, [isOpen])

    const hasError = errorMessage.length > 0

    return (
        <dialog
            ref={dialogRef}
            onCancel={(event) => {
                event.preventDefault()

                if (!isDeleting) {
                    onClose()
                }
            }}
            aria-labelledby="spot-delete-title"
            aria-describedby="spot-delete-description"
            className="fixed inset-0 m-auto
                       w-[calc(100%-2rem)] max-w-md
                       max-h-[calc(100dvh-2rem)]
                       overflow-y-auto rounded-2xl
                       bg-white p-0 shadow-xl
                       backdrop:bg-black/50">

            <div className="p-6 sm:p-8">

                {/* 削除アイコン */}
                <div className="mx-auto mb-4 flex h-14 w-14
                                items-center justify-center
                                rounded-full bg-red-100
                                text-red-700">
                    <svg
                        xmlns="http://www.w3.org/2000/svg"
                        className="h-7 w-7"
                        fill="none"
                        viewBox="0 0 24 24"
                        stroke="currentColor"
                        strokeWidth={2}
                        strokeLinecap="round"
                        strokeLinejoin="round"
                        aria-hidden="true">
                        <path d="M3 6h18" />
                        <path d="M8 6V4h8v2" />
                        <path d="M5 6l1 14h12l1-14" />
                        <path d="M10 10v6" />
                        <path d="M14 10v6" />
                    </svg>
                </div>

                {/* タイトル */}
                <h2
                    id="spot-delete-title"
                    className="mb-4 text-center
                               text-xl font-bold text-red-800">
                    周辺スポットを削除しますか？
                </h2>

                {/* 削除対象 */}
                <div className="mb-4 rounded-lg bg-gray-50 p-4">
                    <p className="mb-1 text-xs text-gray-500">
                        削除対象
                    </p>

                    <p className="break-words font-bold text-gray-900">
                        {spotName}
                    </p>

                    <p className="mt-1 text-sm text-gray-500">
                        スポットID：{spotId}
                    </p>
                </div>

                {/* 削除時の注意事項 */}
                <div
                    id="spot-delete-description"
                    className="mb-6 space-y-2 text-sm text-gray-700">

                    <p>
                        周辺スポットの登録情報と宿との関連付けが
                        削除されます。宿自体は削除されません。
                    </p>

                    <p className="font-medium text-red-700">
                        この操作は取り消せません。
                    </p>
                </div>

                {/* 削除エラー */}
                {hasError && (
                    <div
                        role="alert"
                        className="mb-4 rounded-lg border
                                   border-red-200 bg-red-50 p-4">

                        <p className="break-words text-sm text-red-700">
                            {errorMessage}
                        </p>

                        <p className="mt-2 text-sm text-gray-700">
                            再削除する前にスポットの登録状況を確認してください。
                        </p>
                    </div>
                )}

                {/* 削除処理中の表示 */}
                {isDeleting && (
                    <p
                        role="status"
                        className="mb-4 text-center text-sm text-gray-600">
                        周辺スポットを削除しています...
                    </p>
                )}

                {/* 操作ボタン */}
                <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">

                    <button
                        ref={cancelButtonRef}
                        type="button"
                        onClick={onClose}
                        disabled={isDeleting}
                        className="rounded-lg border border-gray-300
                                   bg-white px-4 py-3 text-sm
                                   font-medium text-gray-700
                                   hover:bg-gray-50
                                   disabled:cursor-not-allowed
                                   disabled:opacity-50">
                        キャンセル
                    </button>

                    {hasError ? (
                        <button
                            type="button"
                            onClick={onCheckStatus}
                            disabled={isDeleting}
                            className="rounded-lg bg-green-700
                                       px-4 py-3 text-sm
                                       font-medium text-white
                                       hover:bg-green-800
                                       disabled:cursor-not-allowed
                                       disabled:opacity-50">
                            登録状況を確認する
                        </button>
                    ) : (
                        <button
                            type="button"
                            onClick={() => void onDelete()}
                            disabled={isDeleting}
                            className="rounded-lg bg-red-700
                                       px-4 py-3 text-sm
                                       font-medium text-white
                                       hover:bg-red-800
                                       disabled:cursor-not-allowed
                                       disabled:opacity-50">
                            {isDeleting ? '削除中...' : '削除する'}
                        </button>
                    )}
                </div>
            </div>
        </dialog>
    )
}

export default SpotDeleteDialog