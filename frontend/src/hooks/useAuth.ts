import { useContext } from 'react'
import { AuthContext } from '../contexts/AuthContext'

//共通認証情報を取得するカスタムHook
export const useAuth = () => {
    const context = useContext(AuthContext)

    if (context === undefined) {
        throw new Error('useAuthはAuthProviderの内部で使用してください')
    }

    return context
}