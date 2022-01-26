offer = ReferralOffer.first
User.all.each do |u|
  next if u.first_name.blank?
  name = u.first_name.parameterize
  existing_slug_count = ReferralLink.where("slug LIKE '#{name}%'").count
  slug = existing_slug_count > 0 ? "#{name}-#{existing_slug_count + 1}" : name

  ReferralLink.create!(owner: u, referral_offer: offer, slug: slug)
end
