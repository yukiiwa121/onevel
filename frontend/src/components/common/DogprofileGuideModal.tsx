import { useEffect, useRef } from 'react'
import type { MouseEvent } from 'react'
import { Link } from 'react-router'

type DogProfileGuideModalProps = {
    isOpen: boolean
    onClose: () => void
}

function DogProfileGuideModal({
    isOpen,
    onClose,
}: DogProfileGuideModalProps){
    const dialogRef = useRef<HTMLDialogElement>(null)
    useEffect(() => {
        const dialog = dialogRef.current

        if(!dialog || !isOpen) return

        const previousOverflow = document.body.style.overflow

        if (!dialog.open) {
            dialog.showModal()
        }

        document.body.style.overflow = 'hidden'
        
        return () => {
            if (dialog.open) {
                dialog.close()
            }

            document.body.style.overflow = previousOverflow
        }
    },[isOpen])
    const handleBackdropClick = (
        e: MouseEvent<HTMLDialogElement>
     ) => {
        if (e.target !== e.currentTarget) return

        const rect = e.currentTarget.getBoundingClientRect()
        const isOutside = e.clientX < rect.left ||
                          e.clientX > rect.right ||
                          e.clientY < rect.top ||
                          e.clientY > rect.bottom
        if (isOutside) {
            onClose()
        }    
    }
    const benefits = [
        '愛犬の写真や名前、犬種を登録',
        '旅行の持ち物や気づきを記録',
        '最大3頭までプロフィールを作成',
    ]

    return (
        <dialog
             ref={dialogRef}
             onClick={handleBackdropClick}
             onCancel={(e) => {
                e.preventDefault()
                onClose()
             }}
             aria-labelledby="dog-profile-guide-title"
             aria-describedby="dog-profile-guide-description"
             className="fixed inset-0 m-auto
                        w-[calc(100%-2rem)] max-w-[420px]
                        max-h-[calc(100dvh-2rem)]
                        overflow-y-auto rounded-2xl
                        bg-white p-0 shadow-xl
                        backdrop:bg-black/50">
             <div className="relative p-6 sm:p-8">
                 {/* 閉じるボタン */}
                 <button type="button"
                        onClick={onClose}
                        aria-label="案内を閉じる"
                        className="absolute right-4 top-4
                        rounded-lg p-2 text-gray-500
                        transition-colors hover:bg-gray-100
                        focus-visible:outline-2
                        focus-visible:outline-green-700">
                            <svg
                                xmlns="http://www.w3.org/2000/svg"
                                className="h-5 w-5"
                                fill="none"
                                viewBox="0 0 24 24"
                                stroke="currentColor"
                                strokeWidth={2}
                                strokeLinecap="round"
                                aria-hidden="true">
                                    <path d="M6 6l12 12M18 6L6 18" />
                            </svg>
                 </button>

                 {/* モーダルの見出し */}
                 <div className="mb-6 text-center">
                     {/* 肉球アイコン */}
                      <div className="mx-auto mb-4 flex h-16 w-16
                                     items-center justify-center
                                     rounded-full bg-green-100
                                     text-green-700">
                                        <svg
                                           xmlns="http://www.w3.org/2000/svg"
                                           className="h-9 w-9"
                                           viewBox="0 0 24 24"
                                           fill="currentColor"
                                           aria-hidden="true">
                                             <ellipse cx="5" cy="9" rx="2.5" ry="3" />
                                             <ellipse cx="10" cy="5" rx="2.5" ry="3" />
                                             <ellipse cx="15" cy="5" rx="2.5" ry="3" />
                                             <ellipse cx="20" cy="9" rx="2.5" ry="3" />
                                             <path d="M12 10c-3 0-7 5-7 8
                                                      0 4 4 4 7 2
                                                      3 2 7 2 7-2
                                                      0-3-4-8-7-8z" />
                                           </svg>
                     </div>

                     {/* タイトル */}
                       <h2 id="dog-profile-guide-title"
                           className="text-xl font-bold text-green-800">
                            愛犬プロフィールを作成しよう
                       </h2>

                     {/* 説明文 */}
                      <p id="dog-profile-guide-description"
                         className="mt-3 text-sm leading-relaxed text-gray-600">
                          愛犬のことを記録して、
                          一緒に過ごす旅をもっと楽しく。
                      </p>
                 </div>

                 {/* 愛犬プロフィールのメリット */}
                  <ul className="mb-6 space-y-3 rounded-xl bg-green-50 p-4">
                     {benefits.map((benefit) => (
                         <li key={benefit}
                             className="flex items-center gap-2
                                       text-sm text-green-800">
                                    <svg
                                       xmlns="http://www.w3.org/2000/svg"
                                       className="h-5 w-5 shrink-0 text-green-600"
                                       fill="none"
                                       viewBox="0 0 24 24"
                                       stroke="currentColor"
                                       strokeWidth={2}
                                       strokeLinecap="round"
                                       strokeLinejoin="round"
                                       aria-hidden="true" >
                                        <circle cx="12" cy="12" r="9" />
                                        <path d="m8 12 3 3 5-6" />
                                    </svg>

                                    <span>{benefit}</span>
                          </li>
                       ))}
                  </ul>

                  {/* 操作ボタン */}
                  <div className="space-y-3">
                     {/* 新規会員登録 */}
                     <button type="button"
                             disabled
                             className="w-full rounded-lg bg-green-700
                                        px-4 py-3 font-semibold text-white
                                        transition-colors hover:bg-green-800
                                        disabled:cursor-not-allowed
                                        disabled:opacity-50">
                                    無料で会員登録する
                     </button>
                    
                     {/* ログイン */}
                     <Link to="/login"
                           onClick={onClose}
                           className="block w-full rounded-lg border border-green-700
                                      px-4 py-3 text-center font-semibold text-green-700
                                      transition-colors hover:bg-green-50
                                      focus-visible:outline-2
                                      focus-visible:outline-green-700">
                                ログインする
                     </Link>
                    
                     {/* 閉じる */}
                     <button type="button"
                             onClick={onClose}
                             className="w-full rounded-lg py-2
                                        text-sm text-gray-500
                                        hover:text-gray-700
                                        focus-visible:outline-2
                                        focus-visible:outline-green-700">
                                    閉じる
                     </button>
                  </div>
              </div>
     </dialog>
    )
}

export default DogProfileGuideModal