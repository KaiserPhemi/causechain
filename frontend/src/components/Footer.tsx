import { BrandMark } from './BrandMark'

export function Footer() {
  return (
    <footer id="about" className="site-footer">
      <div className="container footer-inner">
        <div className="footer-brand">
          <BrandMark />
          <div>
            <p className="footer-title">CauseChain</p>
            <p className="footer-note">
              Milestone-based community funding on Base Sepolia. Test ETH only.
            </p>
          </div>
        </div>

        <nav className="footer-links" aria-label="Footer">
          <a href="#campaigns">Campaigns</a>
          <a href="#how-it-works">How it works</a>
          <a href="https://docs.base.org" target="_blank" rel="noreferrer">
            Base docs
          </a>
        </nav>
      </div>
    </footer>
  )
}
