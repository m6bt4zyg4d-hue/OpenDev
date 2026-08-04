import {
  Activity,
  Bot,
  CheckCircle2,
  CreditCard,
  Globe2,
  Rocket,
  ShieldCheck,
  Sparkles,
  Star,
  Users,
  Wand2
} from 'lucide-react';

const sections = ['Discord Servers', 'Discord Bots', 'Creators', 'Streamers', 'Partners', 'Trending', 'Categories'];
const categories = ['Gaming', 'Anime', 'Music', 'AI', 'Education', 'Crypto', 'Roleplay', 'Developer Tools'];
const listings = [
  { type: 'Server', name: 'Neon Arena', meta: '248K members · Gaming · Verified', score: '98.4', cta: 'Join server' },
  { type: 'Bot', name: 'ModForge AI', meta: 'Moderation, tickets, analytics · 4.9 stars', score: '96.8', cta: 'Invite bot' },
  { type: 'Creator', name: 'LunaCreates', meta: 'YouTube · Twitch · 1.2M followers', score: '95.1', cta: 'View profile' }
];
const staffRoles = [
  ['👑 Thomas - Founder', 'Owner', 'Full access to platform settings, revenue, staff, security, and every dashboard.'],
  ['🛡️ Administrator', 'Admin', 'Manage users, listings, approvals, reports, verification, and categories — never revenue.'],
  ['🔨 Moderator', 'Moderator', 'Review reports, remove harmful content, resolve community issues, and moderate reviews.'],
  ['💬 Helper', 'Helper', 'Answer support tickets, guide new members, and escalate problems without admin tools.'],
  ['🤝 Partner Manager', 'Partner Manager', 'Review partner applications, partner badges, and featured placements without revenue access.']
];
const premiumBenefits = ['Premium badge', 'Profile customization', 'Advanced analytics', 'Creator tools', 'Extra profile modules', 'Priority support'];

export default function GuildListHomePage() {
  return (
    <main className="guild-shell">
      <section className="guild-hero">
        <nav className="guild-topbar" aria-label="GuildList navigation">
          <a className="guild-brand" href="#top"><Sparkles size={22} /> GuildList.gg</a>
          <div className="guild-navlinks">{sections.map((section) => <a key={section} href={`#${section.toLowerCase().replaceAll(' ', '-')}`}>{section}</a>)}</div>
          <a className="guild-cta" href="#submit">Submit listing</a>
        </nav>

        <div className="guild-hero-grid" id="top">
          <div>
            <p className="guild-kicker">Discord discovery and creator growth</p>
            <h1>The premium ecosystem for communities, bots, creators, and streamers.</h1>
            <p className="guild-lede">GuildList.gg helps people discover high-quality Discord servers, trusted bots, verified partners, and online creators through ranked listings, reviews, votes, and professional profiles.</p>
            <div className="guild-actions"><a className="guild-primary" href="#trending"><Rocket size={18} /> Explore trending</a><a className="guild-secondary" href="#premium"><CreditCard size={18} /> GuildList Premium</a></div>
          </div>
          <div className="guild-command-card" aria-label="Platform preview">
            <div className="guild-window-bar"><span /><span /><span /></div>
            <div className="guild-rank-card"><strong>#1 Neon Arena</strong><span>+18,420 votes · 4.9 reviews · 248K members</span></div>
            <div className="guild-vote-row"><button>▲ Upvote</button><button>▼ Downvote</button><span>Quality score 98.4</span></div>
            <p>Ranking combines votes, reviews, activity, verification, and quality signals.</p>
          </div>
        </div>
      </section>

      <section id="trending" className="guild-section">
        <div className="guild-section-heading"><p>TRENDING DISCOVERY</p><h2>One destination for servers, bots, creators, streamers, partners, and categories.</h2></div>
        <div className="guild-listing-grid">{listings.map((item) => <article key={item.name} className="guild-card"><span className="guild-pill">{item.type}</span><h3>{item.name}</h3><p>{item.meta}</p><div className="guild-score"><strong>{item.score}</strong><span>quality score</span></div><button>{item.cta}</button></article>)}</div>
      </section>

      <section id="discord-servers" className="guild-section guild-two-col">
        <div><p className="guild-kicker">SERVER LISTINGS</p><h2>Verified community pages built for owners and members.</h2><p className="guild-muted">Server owners can submit branded pages with logos, banners, descriptions, invite buttons, tags, categories, member counts, owner profiles, reviews, and verification badges.</p></div>
        <div className="guild-checklist"><p><CheckCircle2 size={18} /> Reddit-style upvotes and downvotes</p><p><CheckCircle2 size={18} /> Reviews, activity, and quality-score ranking</p><p><CheckCircle2 size={18} /> Anti-spam and moderation queues</p><p><CheckCircle2 size={18} /> Save favorites and follow owners</p></div>
      </section>

      <section id="discord-bots" className="guild-section guild-two-col reverse">
        <div className="guild-checklist"><p><Bot size={18} /> Bot logo, description, commands, website, support server, reviews, and ratings</p><p><Globe2 size={18} /> Secure invite bot calls through Discord OAuth/API flows</p><p><Users size={18} /> Developer profiles with badges, social links, and support communities</p></div>
        <div><p className="guild-kicker">BOT MARKETPLACE</p><h2>Help developers grow useful Discord tools with trust signals.</h2><p className="guild-muted">Bot pages highlight commands, ratings, support links, and developer ownership so server admins can choose reliable tooling.</p></div>
      </section>

      <section id="creators" className="guild-section">
        <div className="guild-section-heading"><p>CREATORS & STREAMERS</p><h2>Creator pages for Twitch, YouTube, Kick, TikTok, and community links.</h2></div>
        <div className="guild-dashboard-grid"><article className="guild-card"><Users /><h3>GuildList profiles</h3><p>Avatar, banner, bio, followers, badges, favorite communities, votes, and reviews.</p></article><article className="guild-card"><Star /><h3>Featured creators</h3><p>Promote quality creators and streamers with featured placement and partner badges.</p></article><article className="guild-card"><Wand2 /><h3>Growth tools</h3><p>Custom links, social hubs, profile modules, and analytics for audience growth.</p></article></div>
      </section>

      <section id="premium" className="guild-section">
        <div className="guild-section-heading"><p>GUILDLIST PREMIUM</p><h2>Secure Stripe subscriptions without storing payment passwords.</h2></div>
        <div className="guild-pricing"><article><h3>Premium Monthly</h3><strong>$20/mo</strong><p>{premiumBenefits.join(' · ')}</p></article><article className="featured"><h3>Premium Yearly</h3><strong>$199.99/yr</strong><p>All monthly benefits with annual savings for serious creators, developers, and communities.</p></article></div>
      </section>

      <section id="partners" className="guild-section guild-two-col">
        <div><p className="guild-kicker">PARTNER SYSTEM</p><h2>Verified partners with approval workflows and featured placement.</h2><p className="guild-muted">Partner profiles include badges, descriptions, websites, social links, and admin-approved visibility.</p></div>
        <div className="guild-chip-grid">{categories.map((category) => <span key={category}>{category}</span>)}</div>
      </section>

      <section className="guild-section">
        <div className="guild-section-heading"><p>DASHBOARDS & PERMISSIONS</p><h2>Separate staff operations from a private owner-only money panel.</h2></div>
        <div className="guild-admin-layout"><div className="guild-owner-panel"><ShieldCheck /><h3>Owner Revenue Dashboard</h3><p>Only the Owner role can access revenue, subscriptions, payments, analytics, financial reports, payment information, and bank settings.</p></div><div className="guild-role-list">{staffRoles.map(([name, role, desc]) => <article key={role}><b>{name}</b><span>{role}</span><p>{desc}</p></article>)}</div></div>
      </section>

      <section id="submit" className="guild-section guild-two-col">
        <div><p className="guild-kicker">PRODUCTION STACK</p><h2>Next.js, React, Tailwind CSS, Node.js, database security, Discord API, and Stripe.</h2><p className="guild-muted">Protected routes, secure authentication, role permissions, anti-spam controls, database policies, and clean scalable modules support a production-ready launch.</p></div>
        <form className="guild-submit"><label>Listing type<select><option>Discord Server</option><option>Discord Bot</option><option>Creator</option><option>Streamer</option><option>Partner</option></select></label><label>Name<input placeholder="Your server, bot, or creator name" /></label><label>Category<input placeholder="Gaming, AI, Music, Education…" /></label><button type="button">Start submission</button></form>
      </section>

      <section className="guild-footer"><Activity /> GuildList.gg · Discover communities, tools, creators, and streamers</section>
    </main>
  );
}
