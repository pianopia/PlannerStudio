import crown/core
import tiara/components
import tiara/themes/admin

const PlannerStudioCss = """
  .plannerstudio-root { min-height: 100vh; }
  .field-label { display: block; font-size: 0.875rem; font-weight: 600; margin-bottom: 0.25rem; color: var(--tiara-text-muted, #64748b); }
  .form-grid { display: grid; gap: 1rem; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); margin-bottom: 1.5rem; }
  .page-section { margin-bottom: 2rem; }
  .dashboard-grid { display: grid; gap: 1rem; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); }
  .stat-card { padding: 1.25rem; border-radius: 0.75rem; background: var(--tiara-surface, #fff); border: 1px solid var(--tiara-border, #e2e8f0); }
  .stat-card h3 { font-size: 0.875rem; color: var(--tiara-text-muted); margin: 0 0 0.5rem; }
  .stat-card p { font-size: 1.75rem; font-weight: 700; margin: 0; }
  .export-links { list-style: disc; padding-left: 1.5rem; line-height: 1.8; }
  .section-title { font-size: 1.125rem; font-weight: 600; margin: 1.5rem 0 0.75rem; }
"""

proc layout*(content: string): string =
  html"""
    <!DOCTYPE html>
    <html lang="ja">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <title>PlannerStudio — RPG Planning Tool</title>
        {$Tiara.defaultStyles()}
        {$Tiara.adminTheme()}
        <style>{PlannerStudioCss}</style>
      </head>
      <body>
        {content}
      </body>
    </html>
  """
