class ChangeCalendlyLinkTarget < ActiveRecord::Migration[6.0]
  def change
    Comment.where(link_target: 'https://calendly.com/askzeta/zetaconcierge')
      .update_all(
      link_target: 'https://calendly.com/emilyatzeta/zjc-onboarding-session'
    )
  end
end
