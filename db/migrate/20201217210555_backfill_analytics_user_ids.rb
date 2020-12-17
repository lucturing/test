class BackfillAnalyticsUserIds < ActiveRecord::Migration[6.0]
  def change
    AnalyticsEvent.distinct(:reportable_identity_id).pluck(
      :reportable_identity_id
    ).map do |r_id|
      ident = PfmIdentity.find_by(id: r_id)
      next unless ident
      user_id = PfmUser.find_by(id: ident.source_id)&.user&.id
      if user_id
        AnalyticsEvent.where(reportable_identity_id: r_id).update_all(
          user_id: user_id
        )
      end
    end
  end
end
