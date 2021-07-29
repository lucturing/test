# == Schema Information
#
# Table name: external_accounts
#
#  id                              :bigint           not null, primary key
#  account_type                    :string
#  apr_percentage_x_100            :integer
#  apr_type                        :string
#  balance_in_cents                :integer
#  balance_in_cents_subject_to_apr :integer
#  deleted_at                      :datetime
#  interest_charge_amount_in_cents :integer
#  is_overdue                      :boolean
#  last_data_update_at             :datetime
#  last_payment_amount_in_cents    :integer
#  last_payment_date               :date
#  last_statement_balance_in_cents :integer
#  last_statement_issue_date       :string
#  limit_in_cents                  :integer
#  linked                          :boolean
#  mask                            :string
#  minimum_payment_amount_in_cents :integer
#  name                            :string
#  next_payment_due_date           :date
#  official_name                   :string
#  plaid_access_token              :string
#  plaid_public_token              :string
#  unlinked_first_at               :datetime
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer
#  creator_id                      :integer
#  deleted_by_id                   :integer
#  original_object_id              :integer
#  plaid_id                        :string
#  plaid_institution_id            :string
#  plaid_webhook_id                :string
#
# Indexes
#
#  index_external_accounts_on_account_id          (account_id)
#  index_external_accounts_on_account_type        (account_type)
#  index_external_accounts_on_creator_id          (creator_id)
#  index_external_accounts_on_deleted_at          (deleted_at)
#  index_external_accounts_on_linked              (linked)
#  index_external_accounts_on_plaid_access_token  (plaid_access_token)
#  index_external_accounts_on_plaid_webhook_id    (plaid_webhook_id)
#
require 'rails_helper'

RSpec.describe ExternalAccount, type: :model do
  it { should have_one(:pfm_institution) }
  it { should belong_to(:creator) }
  it { should belong_to(:account) }
  it { should have_many(:bills) }

  let(:external_account) { create :external_account, linked: true }
  describe '#flag_unlinked' do
    it 'sets linked to false' do
      expect { external_account.flag_unlinked }.to(
        change { external_account.linked }.to(false)
      )
    end

    it 'creates an activity event for the creator' do
      expect { external_account.flag_unlinked }.to(
        change do
          external_account.creator.activity_events.where(
            event: Activity::ExternalAccounts::Unlinked::EVENT
          ).count
        end.by(1)
      )
    end

    it 'doesnt create an activity event if already unlinked' do
      external_account.update(linked: false)
      expect { external_account.flag_unlinked }.to_not(
        change do
          ActivityEvent.where(
            event: Activity::ExternalAccounts::Unlinked::EVENT
          ).count
        end
      )
    end
  end
end
