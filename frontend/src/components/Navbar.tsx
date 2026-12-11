import { BrandMark } from './BrandMark'

const navigation = [
  { href: '#campaigns', label: 'Campaigns' },
  { href: '#how-it-works', label: 'How it works' },
  { href: '#about', label: 'About' },
]

export function Navbar() {
  return (
    <header className="site-header">
      <div className="container navbar">
        <a className="brand" href="/" aria-label="CauseChain home">
          <BrandMark />
          <span>CauseChain</span>
        </a>

        <nav className="nav-links" aria-label="Primary">
          {navigation.map((item) => (
            <a key={item.href} href={item.href}>
              {item.label}
            </a>
          ))}
        </nav>

        <div className="nav-actions">
          <span className="network-badge">
            <span className="network-dot" aria-hidden="true" />
            Base Sepolia
          </span>
          <button type="button" className="button button-primary button-sm">
            Connect wallet
          </button>
        </div>
      </div>
    </header>
  )
}
