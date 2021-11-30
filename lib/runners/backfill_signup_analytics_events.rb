AnalyticsEvent
  .where(name: 'sign-up', user: nil)
  .each do |ae|
    user = PfmUser.find_by(reportable_identity: ae.pfm_identity)&.user
    ae.update!(user: user) if user.present?
  end
