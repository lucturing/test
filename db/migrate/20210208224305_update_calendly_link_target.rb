class UpdateCalendlyLinkTarget < ActiveRecord::Migration[6.0]
  def change
    Comment.where(
      link_target: 'https://calendly.com/emilyatzeta/zjc-onboarding-session'
    ).update_all(link_target: 'https://calendly.com/zeta-concierge/onboarding')
  end
end
