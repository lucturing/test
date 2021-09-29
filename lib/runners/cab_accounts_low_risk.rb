users = Cohort.find(4).users
account_ids =
  AccountOwnership.where(users: users).distinct(:account_id).pluck(:account_id)
Account
  .where(id: account_ids)
  .map do |a|
    a.update(risk_score: 'min', risk_score_admin_override: true)
    Limits::Upserter.new(
      limited_object: a,
      context: LimitRestriction::RISK_UPDATED_CONTEXT
    ).process
  end
