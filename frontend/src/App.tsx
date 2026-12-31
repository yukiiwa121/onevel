import './App.css'
import { Routes, Route, Navigate } from 'react-router'
import HomePage from './pages/HomePage'
import SearchResultsPage from './pages/SearchResultsPage'
import PublicHotelDetailPage from './pages/PublicHotelDetailPage'
import LoginPage from './pages/LoginPage'
import AdminRoute from './components/auth/AdminRoute'
import ForbiddenPage from './pages/ForbiddenPage'
import DashboardPage from './pages/admin/DashboardPage'
import HotelCreatePage from './pages/admin/HotelCreatePage'
import HotelListPage from './pages/admin/HotelListPage'
import HotelDetailPage from './pages/admin/HotelDetailPage'
import HotelEditPage from './pages/admin/HotelEditPage'
import RegisterPage from './pages/RegisterPage'
import DogProfilesPage from './pages/DogProfilesPage'
import MemberRoute from './components/auth/MemberRoute'

function App() {
  return (
    <Routes>
      {/* 共通ルート */}
      <Route path="/" element={<HomePage />} />
      <Route path="/hotels" element={<SearchResultsPage />} />
      <Route path="/hotels/:id" element={<PublicHotelDetailPage />} />
      <Route path="/login" element={<LoginPage />} />
      <Route path="/register" element={<RegisterPage />} />
      <Route path="/forbidden" element={<ForbiddenPage />} />

      {/* 一般会員専用ルート */}
      <Route element={<MemberRoute />}>
          <Route
              path="/dog-profiles"
              element={<DogProfilesPage />}
          />
      </Route>

      {/* 管理者専用ルート */}
      <Route path="/admin" element={<AdminRoute />}>
          <Route index element={<Navigate to="dashboard" replace />} />
          <Route path="dashboard" element={<DashboardPage />} />
          <Route path="hotels" element={<HotelListPage />} />
          <Route path="hotels/new" element={<HotelCreatePage />} />
          <Route path="hotels/:id" element={<HotelDetailPage />} />
          <Route path="hotels/:id/edit" element={<HotelEditPage />} />
      </Route> 
    </Routes>
  )
}

export default App
