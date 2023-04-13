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
  .where(kyc_evaluation_token: nil)
  .find_each do |pa|
    pa.update(
      kyc_evaluation_token: pa.alloy_entity_token,
      kyced_at:
        pa.kyc_datum&.created_at || pa.account_applications.first&.created_at
    )
  end

PersonApplication
  .where('person_applications.id > ?', 48_400)
  .where(kyc_entity_token: nil)
  .map do |pa|
    next unless pa.kyc_datum
    token =
      pa.kyc_datum.alloy_full['entity_token'] ||
        pa.kyc_datum.alloy_full.dig('table', 'entity_token')
    pa.kyc_entity_token = token if token

    token =
      pa.kyc_datum.alloy_full['evaluation_token'] ||
        pa.kyc_datum.alloy_full.dig('table', 'evaluation_token')

    pa.kyc_evaluation_token = token if token
    pa.save!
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
