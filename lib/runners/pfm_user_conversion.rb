pfmers =
  PfmUser.where('email NOT LIKE ?', 'invited-by-%').where.not(claimed_on: nil)
total_pfm_user_count = pfmers.count

qualifiers =
  begin
    User
      .where(pfm_user_id: pfmers.pluck(:id))
      .find_each
      .select do |jc_user|
        pfm_user = jc_user.pfm_user
        pfm_user.env_initialized_on? &&
          pfm_user.env_initialized_on < jc_user.created_at
      end
  end

account_openers = qualifiers.select { |u| u.accounts.length > 0 }

puts "Total claimed MM users: #{total_pfm_user_count} | Conversions: #{qualifiers.count} | Conversions w/Account: #{account_openers.count}"
puts "MM users converted to JC users: #{((qualifiers.count / total_pfm_user_count.to_f) * 100).round(2)}%"
puts "MM users converted to JC users w/an account at some point: #{((account_openers.count / total_pfm_user_count.to_f) * 100).round(2)}%"
