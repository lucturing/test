class BackfillKycOutcomeOnPersonApplications < ActiveRecord::Migration[6.1]
  def change
    # KycDatum.where.not(outcome: nil).find_each do |kyc_datum|
    #   next unless kyc_datum.person_application
    #   outcome = if kyc_datum.outcome == 'Approved'
    #     'approved'
    #   elsif kyc_datum.outcome == 'Denied'
    #     'denied'
    #   elsif kyc_datum.outcome == 'Manual Review'
    #     'manual_review'
    #   end
    #   kyc_datum.person_application.update(kyc_status: outcome)
    # end
  end
end
