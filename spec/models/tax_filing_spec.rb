# == Schema Information
#
# Table name: tax_filings
#
#  id                           :bigint           not null, primary key
#  billed_at                    :datetime
#  billing_status               :string
#  estimator_amount_in_cents    :integer
#  estimator_status             :string           default("NOT_STARTED"), not null
#  estimator_updated_at         :datetime
#  federal_return_status        :string
#  federal_tax_liability        :integer
#  filing_cancelled_at          :datetime
#  filing_completed_at          :datetime
#  filing_started_at            :datetime
#  filing_submitted_at          :datetime
#  filing_type                  :string
#  last_data_update_at          :datetime
#  last_federal_submission_date :date
#  last_state_submission_date   :date
#  next_update_at               :datetime
#  only_filing_federal          :boolean
#  raw_data                     :jsonb            not null
#  state_filed_in               :string
#  state_return_status          :string
#  state_tax_liability          :integer
#  status                       :string           default("NOT_STARTED")
#  user_touched                 :boolean          default(FALSE), not null
#  year                         :integer          not null
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  april_model_id               :string
#  parent_id                    :bigint
#  user_id                      :bigint           not null
#
# Indexes
#
#  index_tax_filings_on_billing_status       (billing_status)
#  index_tax_filings_on_last_data_update_at  (last_data_update_at)
#  index_tax_filings_on_parent_id            (parent_id)
#  index_tax_filings_on_status               (status)
#  index_tax_filings_on_user_id              (user_id)
#  index_tax_filings_on_user_id_and_year     (user_id,year) UNIQUE
#  index_tax_filings_on_year                 (year)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
require 'rails_helper'

RSpec.describe TaxFiling, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.second }
  let(:tax_filing_parent) { create(:tax_filing, user: user, year: 2023) }
  let!(:tax_filing) do
    create(:tax_filing, year: 2023, user: partner, parent: tax_filing_parent)
  end

  describe 'associations' do
    it { should belong_to(:user) }
    it { should have_many(:internal_adjustments) }
  end

  describe '#locked?' do
    it 'returns true if the tax_filing record has a parent' do
      expect(tax_filing.locked?).to be true
    end
  end

  describe '#notify_subscriptions' do
    context 'new record' do
      let!(:tax_filing) do
        build(:tax_filing, year: 2023, user: partner, parent: tax_filing_parent)
      end

      it 'is called on create' do
        expect(tax_filing).to receive(:notify_subscriptions).at_least(:once)
        tax_filing.save
      end
    end

    it 'is called on save' do
      tax_filing_parent # triggers create
      expect(tax_filing_parent).to receive(:notify_subscriptions)
      tax_filing_parent.update(status: 'yea boi')
    end

    it 'notifies pusher' do
      tax_filing_parent # triggers create
      notifier =
        Sockets::Deliverer.new(
          obj: tax_filing_parent,
          event: 'taxFiling.update'
        )
      expect(notifier).to receive(:process)
      expect(Sockets::Deliverer).to receive(:new).with(
        obj: tax_filing_parent,
        event: 'taxFiling.update'
      ).and_return notifier
      tax_filing_parent.notify_subscriptions
    end
  end
end
