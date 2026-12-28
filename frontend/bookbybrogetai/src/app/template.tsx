/** Every page fades in on arrival. Opacity only, so pinned bars and dropdowns stay in place. */
export default function Template({ children }: { children: React.ReactNode }) {
  return <div className="fade-in">{children}</div>;
}
