import Header from '../components/common/Header'
import HeroSection from '../components/home/HeroSection'
import ExperienceSelector from '../components/home/ExperienceSelector'

function HomePage() {
 return (
    <div className="relative flex min-h-svh flex-col bg-onevel-cream font-onevel-sans">
       <Header transparent/>
       
        <main className="flex flex-1 flex-col">
          <HeroSection />
          <ExperienceSelector />
        </main>
    </div>
  ) 
}

export default HomePage
