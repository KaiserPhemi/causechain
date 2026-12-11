import { Footer } from './components/Footer'
import { Navbar } from './components/Navbar'
import { HomePage } from './pages/HomePage'
import './App.css'

function App() {
  return (
    <div className="app-shell">
      <Navbar />
      <HomePage />
      <Footer />
    </div>
  )
}

export default App
