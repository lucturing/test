class AddIndexesToTimestampsUsedForFiltersToReferrals < ActiveRecord::Migration[6.1]
  def change
    # unexpired impressions
    add_index :referral_logs, %i[expired_at referred_user_id]

    # for_processing_on
    add_index :referral_logs,
              %i[
                invalidated_at
                expired_at
                converted_full_at
                processed_at
                process_on
              ],
              name: :for_processing_on_index

    # partially_converted
    add_index :referral_logs,
              %i[expired_at converted_at converted_full_at],
              name: :partially_converted_index

    add_index :referral_links, :flagged_at
    add_index :referral_links, :deactivated_at
  end
end
