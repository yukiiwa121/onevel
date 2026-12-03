import './App.css'
import { Routes, Route } from 'react-router'
import HomePage from './pages/HomePage'
import SearchResultsPage from './pages/SearchResultsPage'
import LoginPage from './pages/LoginPage'
import AdminRoute from './components/auth/AdminRoute'
import ForbiddenPage from './pages/ForbiddenPage'
import DashboardPage from './pages/admin/DashboardPage'

function App() {
  return (
    <Routes>
      {/* 共通ルート */}
      <Route path="/" element={<HomePage />} />
      <Route path="/hotels" element={<SearchResultsPage />} />
      <Route path="/login" element={<LoginPage />} />
      <Route path="/forbidden" element={<ForbiddenPage />} />

      {/* 管理者専用ルート */}
      <Route path="/admin" element={<AdminRoute />}>
          <Route path="dashboard" element={<DashboardPage />} />
      </Route> 
    </Routes>
  )
}

export default App
