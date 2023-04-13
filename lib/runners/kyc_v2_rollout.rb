# update association through the join table
AccountApplication
  .where.not(deprecated_person_application_ids: [])
  .find_each do |aa|
    aa.update(
      person_applications:
        PersonApplication.where(id: aa.deprecated_person_application_ids)
    )
  end

# backfill PersonApplication kyc status
PersonApplication
  .where(kyc_status: nil)
  .find_each do |pa|
    if pa.kyc_datum&.outcome == 'Approved'
      pa.update(kyc_status: 'approved')
      next
    elsif pa.kyc_datum&.outcome == 'Denied'
      pa.update(kyc_status: 'denied')
      next
    elsif pa.kyc_datum&.outcome == 'Manual Review'
      pa.update(kyc_status: 'manual_review')
      next
    end

    unless pa.kyc_datum
      if pa.account_applications.present?
        if pa.account_applications.last.status == 'approved'
          pa.update(kyc_status: 'approved')
        elsif pa.account_applications.last.status == 'manual_review'
          pa.update(kyc_status: 'manual_review')
        elsif pa.account_applications.last.status == 'rejected'
          pa.update(kyc_status: 'denied')
        end
      end
    end
  end

# backfill kyc required
PersonApplication.where(kyc_status: 'approved').update_all(kyc_required: false)

# backfill evaluation ids
PersonApplication
  .where(evaluation_id: nil)
  .find_each do |pa|
    pa.update(
      evaluation_id: pa.alloy_entity_token,
      kyced_at:
        pa.kyc_datum&.created_at || pa.account_applications.first&.created_at
    )
  end

KycDatum.find_each do |kd|
  next unless kd.person_application
  if kd.alloy_full['entity_token']
    kd.person_application.kyc_entity_token = kd.alloy_full['entity_token']
  end

  if kd.alloy_full['evaluation_token']
    kd.person_application.evaluation_id = kd.alloy_full['evaluation_token']
  end
end

# invalidate person applications where the address changed w/ TP
Profile
  .where.not(address_updated_at: nil)
  .find_each do |profile|
    profile
      .user
      .person_applications
      .where('submitted_at < ?', profile.address_updated_at)
      .update_all(invalidated_at: profile.address_updated_at)
  end
