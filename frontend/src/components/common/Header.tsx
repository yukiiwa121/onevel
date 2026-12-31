import { useEffect, useRef, useState } from 'react'
import { Link } from 'react-router'
import { useAuth } from '../../hooks/useAuth'
import DogProfileGuideModal from './DogprofileGuideModal'

type HeaderProps = { transparent?: boolean }
function Header({transparent = false }: HeaderProps) {
    const { user, isAuthenticated, isAdmin, isLoading, authError, refreshUser, logout, } = useAuth()
    const isMember = user?.role === 'member'
    const isOperator = user?.role === 'operator'
    const [isMenuOpen, setIsMenuOpen] = useState<boolean>(false)
    const [isLoggingOut, setIsLoggingOut] = useState<boolean>(false)
    const [logoutError, setLogoutError] = useState<string | null>(null)
    const logoutInProgressRef = useRef(false)
    const menuButtonRef = useRef<HTMLButtonElement>(null)
    const menuRef = useRef<HTMLDivElement>(null)
    const wasDogProfileGuideOpen = useRef(false)
    const [isDogProfileGuideOpen, setIsDogProfileGuideOpen] = useState<boolean>(false)
    const canOpenMenu = !isLoading && !authError && (!isAuthenticated || isMember || isAdmin || isOperator )
    const isMenuVisible = isMenuOpen && canOpenMenu
    const toggleMenu = () => {
        setIsMenuOpen((prev) => !prev)
    }
    const closeMenu = () => {
        setIsMenuOpen(false)
    }
    const openDogProfileGuide = () => {
        closeMenu()
        setIsDogProfileGuideOpen(true)
    }
    const closeDogProfileGuide = () => {
        setIsDogProfileGuideOpen(false)
    }
    const handleRetryAuth = async () => {
        if (isLoading) return

        closeMenu()
        await refreshUser()
    }

    //ログアウト処理
    const handleLogout = async () => {
        if (
            logoutInProgressRef.current ||
            isLoading ||
            authError ||
            !isAuthenticated
        ) return

        logoutInProgressRef.current = true
        setIsLoggingOut(true)
        setLogoutError(null)

        try {
            await logout()
            closeMenu()
        } catch (error) {
            setLogoutError(
                error instanceof Error ? error.message : 'ログアウトに失敗しました'
            )
        } finally {
            logoutInProgressRef.current = false
            setIsLoggingOut(false)
        }
    }

    useEffect(() => {
        if (
            wasDogProfileGuideOpen.current &&
            !isDogProfileGuideOpen
        ) {
            menuButtonRef.current?.focus()
        }

        wasDogProfileGuideOpen.current =
            isDogProfileGuideOpen
     }, [isDogProfileGuideOpen])

     useEffect(() => {
        if (!isMenuVisible) return

        const handleOutsideClick = (e: PointerEvent) => {
            if(logoutInProgressRef.current) return
            const target = e.target

            if (!(target instanceof Node)) return
            if (
                menuRef.current?.contains(target) ||
                menuButtonRef.current?.contains(target)
            ) {
                return
            }
            setIsMenuOpen(false)
        }

        const handleKeyDown = (e: KeyboardEvent) => {
            if (logoutInProgressRef.current) return
            if (e.key === 'Escape' ) {
                e.preventDefault()
                setIsMenuOpen(false)
                menuButtonRef.current?.focus()
            }
        }
        document.addEventListener(
            'pointerdown',
            handleOutsideClick
        )

        document.addEventListener(
            'keydown',
            handleKeyDown
        )

        return () => {
            document.removeEventListener(
                'pointerdown',
                handleOutsideClick
            )

            document.removeEventListener(
                'keydown',
                handleKeyDown
            )
        }
    }, [isMenuVisible])

    return (
        <header className={`z-40 px-4 py-3 sm:px-6 lg:px-8
                        ${transparent
                            ? 'absolute inset-x-0 top-0 bg-transparent'
                            : 'relative border-b border-onevel-primary/10 bg-white'
                        }`}>
            <div className="flex w-full items-center justify-between gap-3">

                {/* OneVelのロゴ */}
                <Link to="/" className="shrink-0">
                    <img
                        src={transparent
                                ? '/images/onevel-header-clear.png'
                                :'/images/onevel-header.png'
                        }
                        alt="OneVel"
                        className="h-10 w-auto object-contain sm:h-12"/>
                </Link>

                {/* ヘッダー右側 */}
                <div className="flex min-w-0 items-center gap-2 sm:gap-3">

                    {/* 認証情報 */}
                    {isLoading ? (
                        <div
                            role="status"
                            className={`flex min-w-0 items-center gap-2 text-sm
                                        ${transparent ? 'text-white' : 'text-gray-500'}`}
                        >
                            <span
                                aria-hidden="true"
                                className="h-4 w-4 shrink-0 animate-spin rounded-full
                                        border-2 border-green-200 border-t-green-700"
                            />
                            <span className="truncate">確認中...</span>
                        </div>
                    ) : authError ? (
                        <div className={`flex min-w-0 flex-col items-end gap-1
                                        ${transparent ? 'rounded-lg bg-white/95 p-2' : ''}`}>
                            {/* エラーメッセージ */}
                            <span role="alert" className="text-xs font-medium text-red-700">
                                認証確認エラー
                            </span>

                            {/* 再試行ボタン */}
                            <button type="button" onClick={handleRetryAuth}
                                    disabled={isLoading}
                                    className="rounded-md border border-green-300
                                               px-2 py-1 text-xs font-medium
                                               text-green-800 transition-colors
                                               hover:bg-green-50
                                               focus-visible:outline-2
                                               focus-visible:outline-green-700
                                               disabled:cursor-not-allowed
                                               disabled:opacity-50">
                                    再試行
                                </button>
                        </div>
                    ) : isAuthenticated && user? (
                        <div className="flex min-w-0 items-center gap-2">
                            {/* 管理者ラベル */}
                             {isAdmin && (
                                <span className="shrink-0 whitespace-nowrap rounded-md
                                                 bg-green-100 px-2 py-1 text-xs
                                                 font-medium text-green-800">
                                    管理者
                                </span>)}
                            {/* ユーザー名 */ }
                            <span
                                title={user.name}
                                className={`min-w-0 max-w-24 truncate text-sm font-medium
                                            sm:max-w-40 lg:max-w-56
                                            ${transparent ? 'text-white' : 'text-green-800'}`}
                            >
                                {user.name}
                            </span>
                        </div>
                    ) : null }

                 {/* メニューボタン */}
                 <button 
                     ref={menuButtonRef}
                     type="button"
                     onClick={toggleMenu}
                     disabled={!canOpenMenu || isLoggingOut}
                     aria-label={isMenuVisible ? 'メニューを閉じる' : 'メニューを開く'}
                     aria-expanded={isMenuVisible}
                     aria-controls={ isMenuVisible ? 'header-menu' : undefined }
                     className={`flex shrink-0 flex-col items-center gap-1 rounded-lg px-2 py-2 sm:px-3
                               transition-colors focus-visible:outline-2
                               disabled:cursor-not-allowed
                               disabled:opacity-50 disabled:hover:bg-transparent
                               ${transparent
                                    ?'text-white hover:bg-white/15 focus-visible:outline-white'
                                    :'text-green-800 hover:bg-green-50 focus-visible:outline-green-700'
                               }`}>
                       <svg
                         xmlns="http://www.w3.org/2000/svg"
                         className="h-7 w-7"
                         fill="none"
                         viewBox="0 0 24 24"
                         stroke="currentColor"
                         strokeWidth={2}
                         strokeLinecap="round"
                         aria-hidden="true">
                            {isMenuVisible ? (
                                <path d="M6 6l12 12M18 6L6 18" />
                            ) : (
                                <path d="M4 6h16M4 12h16M4 18h16" />
                            )}
                        </svg>

                        <span className="text-xs font-medium">
                            {isMenuVisible ? '閉じる' : 'メニュー'}
                        </span>
                 </button>
                </div>
            </div>
            {/* ログアウトエラー */}
            {logoutError && (
                <div role="alert"
                     className="mt-3 rounded-lg border border-red-200
                                bg-red-50 px-4 py-3 text-sm text-red-700">
                            {logoutError}
                </div>
            )}
            {/* 展開メニュー */}
            {isMenuVisible && (
                <div ref={menuRef}
                     id="header-menu"
                     className="absolute right-3 top-full mt-2 w-64 max-w-[calc(100vw-1.5rem)]
                                rounded-xl border border-green-100 bg-white p-4 shadow-lg
                                sm:right-5 sm:max-w-[calc(100vw-2.5rem)]">
                                     {/* 未ログイン時のメニュー */ }
                                       {!isAuthenticated && (
                                         <nav aria-label="未ログイン時のメニュー"
                                             className="flex flex-col divide-y divide-green-100">
                                             
                                             {/* 愛犬プロフィール */}
                                              <button type="button"
                                                      onClick={openDogProfileGuide}
                                                      className="w-full rounded-lg px-3 py-3
                                                                 text-left text-sm font-medium text-green-800
                                                                 transition-colors hover:bg-green-50
                                                                 focus-visible:outline-2
                                                                 focus-visible:outline-green-700">
                                                          愛犬プロフィール
                                                </button>

                                             {/* 新規会員登録 */}
                                              <Link to="/register" onClick={closeMenu}
                                                      className="w-full rounded-lg px-3 py-3
                                                                  text-sm font-medium text-green-800
                                                                  transition-colors hover:bg-green-50">
                                                            新規会員登録
                                              </Link>

                                              {/* ログイン */}
                                                <Link to="/login" onClick={closeMenu}
                                                      className="block rounded-lg px-3 py-3
                                                                 text-sm font-medium text-green-800
                                                                 transition-colors hover:bg-green-50">
                                                            ログイン
                                                </Link>                
                                         </nav>
                                       )}

                                     {/* 一般会員のメニュー */}
                                       {isMember && (
                                         <nav aria-label="一般会員のメニュー"
                                              className="flex flex-col divide-y divide-green-100">
                                                {/* 愛犬プロフィール */ }
                                                   <Link to="/dog-profiles"
                                                         onClick={closeMenu}
                                                           className="w-full rounded-lg px-3 py-3
                                                                      text-left text-sm font-medium text-green-800">
                                                                    愛犬プロフィール
                                                    </Link>
                                                {/* ログアウト */ }
                                                  <button type="button"
                                                          onClick={handleLogout}
                                                          disabled={isLoggingOut || isLoading}
                                                          aria-busy={isLoggingOut}
                                                          className="w-full rounded-lg px-3 py-3
                                                                     text-left text-sm font-medium text-green-800
                                                                     transition-colors hover:bg-green-50
                                                                     focus-visible:outline-2
                                                                     focus-visible:outline-green-700 
                                                                     disabled:cursor-not-allowed 
                                                                     disabled:opacity-50
                                                                     disabled:hover:bg-transparent">
                                                            { isLoggingOut ? 'ログアウト中...' : 'ログアウト' }
                                                    </button>
                                            </nav>
                                       )}
                                     
                                     {/* 管理者のメニュー */ }
                                       {isAdmin && (
                                           <nav aria-label="管理者メニュー"
                                                className="flex flex-col divide-y divide-green-100">
                                                    {/* 管理者ダッシュボード */ }
                                                    < Link to="/admin/dashboard"
                                                           onClick={closeMenu}
                                                            className="block w-full px-4 py-3
                                                                       text-left text-sm text-green-800
                                                                       hover:bg-green-50">

                                                            管理者ダッシュボード
                                                    </Link>

                                                    {/* ログアウト */ }
                                                    <button type="button"
                                                            onClick={handleLogout}
                                                            disabled={isLoggingOut || isLoading}
                                                            aria-busy={isLoggingOut}
                                                            className="w-full rounded-lg px-3 py-3
                                                                       text-left text-sm font-medium text-green-800
                                                                       transition-colors hover:bg-green-50
                                                                       focus-visible:outline-2
                                                                       focus-visible:outline-green-700
                                                                       disabled:cursor-not-allowed
                                                                       disabled:opacity-50
                                                                       disabled:hover:bg-transparent">
                                                            { isLoggingOut ? 'ログアウト中...' : 'ログアウト'}
                                                    </button>
                                           </nav>
                                       )}
                                       {/* 宿運営者のメニュー */}
                                         {isOperator && (
                                            <nav
                                                aria-label="宿運営者のメニュー"
                                                className="flex flex-col divide-y divide-green-100">
                                             {/* ログアウト */}
                                             <button
                                                 type="button"
                                                 onClick={handleLogout}
                                                 disabled={isLoggingOut || isLoading}
                                                 aria-busy={isLoggingOut}
                                                 className="w-full rounded-lg px-3 py-3
                                                            text-left text-sm font-medium text-green-800
                                                            transition-colors hover:bg-green-50
                                                            focus-visible:outline-2
                                                            focus-visible:outline-green-700
                                                            disabled:cursor-not-allowed
                                                            disabled:opacity-50
                                                            disabled:hover:bg-transparent" >
                                                 {isLoggingOut ? 'ログアウト中...' : 'ログアウト'}
                                             </button>
                                          </nav>
                                    )}
                                </div>
            )}
            {/* 愛犬プロフィール案内モーダル */}
             <DogProfileGuideModal
                isOpen={isDogProfileGuideOpen}
                onClose={closeDogProfileGuide} />
        </header>
    )
}

export default Header