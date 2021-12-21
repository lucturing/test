# == Schema Information
#
# Table name: check_deposits
#
#  id                      :bigint           not null, primary key
#  amount_in_cents         :integer          not null
#  back_image_file_name    :string
#  completion_estimate     :datetime
#  front_image_file_name   :string
#  memo                    :string
#  no_error_notify         :boolean          default(FALSE), not null
#  os_name                 :string
#  os_version              :string
#  release_status          :string
#  sent_at                 :datetime
#  submitted_at            :datetime
#  to_type                 :string           not null
#  tp_error                :string
#  tp_status               :string
#  transaction_appeared_at :datetime
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :integer          not null
#  back_tp_file_id         :string
#  creator_id              :integer          not null
#  front_tp_file_id        :string
#  to_id                   :integer          not null
#  tp_id                   :string
#
# Indexes
#
#  index_check_deposits_on_account_id               (account_id)
#  index_check_deposits_on_creator_id               (creator_id)
#  index_check_deposits_on_to_id_and_to_type        (to_id,to_type)
#  index_check_deposits_on_tp_id                    (tp_id) UNIQUE
#  index_check_deposits_on_tp_status                (tp_status)
#  index_check_deposits_on_transaction_appeared_at  (transaction_appeared_at)
#
require 'rails_helper'

RSpec.describe CheckDeposit, type: :model do
  let(:account) { create(:account, tp_id: 'cba321') }
  let(:user) { account.users.first }
  let(:goal) do
    create(:goal, account: account, user_ids: [user.id], creator: user)
  end
  let(:args) do
    {
      id: 1234,
      front_image_file_name: 'front.jpg',
      back_image_file_name: 'back.jpg',
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      memo: 'This is for a test',
      os_name: 'ios',
      os_version: '14',
      submitted_at: Time.now.utc,
      back_tp_file_id: 'file1',
      front_tp_file_id: 'file2',
      account: account
    }
  end
  let(:subject) { CheckDeposit.new(args) }

  describe '.enqueue_status_updates' do
    let(:to_enqueue) do
      subject.id = nil
      subject.tp_id = 'abc123'
      subject.tp_status = 'pending'
      subject.save!
      subject
    end

    let(:past_time) do
      dep = CheckDeposit.new(args.except(:id))
      dep.tp_id = 'abc124'
      subject.tp_status = 'pending'
      subject.submitted_at = 31.days.ago
      dep.save!
      dep
    end

    let(:completed) do
      dep = CheckDeposit.new(args.except(:id))
      dep.tp_id = 'abc125'
      subject.tp_status = 'returned'
      dep.save!
      dep
    end

    it 'enqueues a job for eligible deposits' do
      expect(CheckDeposits::UpdaterJob).to receive(:perform_later).with(
        id: to_enqueue.id
      )
      expect(CheckDeposits::UpdaterJob).to_not receive(:perform_later).with(
                                                 id: past_time.id
                                               )
      expect(CheckDeposits::UpdaterJob).to_not receive(:perform_later).with(
                                                 id: completed.id
                                               )
      described_class.enqueue_status_updates
    end
  end

  describe '#back_image_url' do
    it 'returns the results of the check image uploader get request' do
      expect(SecureFiles::CheckImageUploader).to receive(:get_url_for).with(
        'back.jpg'
      ).and_return 'http://hi.com'
      expect(subject.back_image_url).to eq 'http://hi.com'
    end
  end

  describe '#front_image_url' do
    it 'returns the results of the check image uploader get request' do
      expect(SecureFiles::CheckImageUploader).to receive(:get_url_for).with(
        'front.jpg'
      ).and_return 'http://hi.com'
      expect(subject.front_image_url).to eq 'http://hi.com'
    end
  end

  describe 'deposit_account' do
    it 'returns the account when the to is the account' do
      expect(subject.deposit_account).to eq account
    end

    it 'returns the account when the to is a goal' do
      args[:to] = goal
      expect(subject.to_type).to eq 'Goal'
      expect(subject.deposit_account).to eq account
    end
  end

  describe '#deposit' do
    it 'raises an error if it has a tp_id' do
      subject.tp_id = 'abc123'
      expect { subject.deposit }.to raise_error(Exception)
    end

    it 'triggers the check deposit creator' do
      expect(subject.vault_client.check_deposit_api).to receive(:create).with(
        params: {
          account_id: 'cba321',
          amount: '100.00',
          back_image_file_id: 'file1',
          front_image_file_id: 'file2',
          device: {
            os_name: 'ios',
            os_version: '14'
          },
          person_id: user.owner_id_for_account(account)
        }
      )
      subject.deposit
    end
  end

  describe '#run_predictions' do
    let(:subject) { CheckDeposit.create!(args) }

    it 'is called on create' do
      ck = CheckDeposit.new(args)
      expect(ck).to receive(:run_predictions)
      ck.save
    end

    it 'creates the expected prediction item' do
      item = subject.prediction_items.first
      expect(item.amount_in_cents).to eq subject.amount_in_cents
      expect(item.amount_type).to eq 'credit'
      expect(item.code).to eq 'check_deposit'
      expect(item.status).to eq 'active'
      expect(item.confidence_score).to eq 100
      expect(item.account).to eq account
    end
  end

  describe '#update_prediction_data' do
    let(:subject) do
      CheckDeposit.create!(args.merge(completion_estimate: 5.days.from_now))
    end

    let(:pt) { subject.reload.prediction_items.first.possible_trans.first }

    it 'returns true if there are no predictions' do
      subject.prediction_items.destroy_all
      expect(subject.update_prediction_data).to eq true
    end

    it 'is called when the completion estimate updates' do
      expect(pt.display_date).to eq subject.completion_estimate.to_date
      expect(subject).to receive(:update_prediction_data).and_call_original
      subject.update(completion_estimate: Date.current.beginning_of_day)
      expect(pt.reload.display_date).to eq Date.current
    end

    it 'expires the possible trans if the status becomes error' do
      expect(pt.expired_at).to eq nil
      expect(subject).to receive(:update_prediction_data).and_call_original
      subject.update(tp_status: 'error')
      expect(pt.reload.expired_at).to_not eq nil
    end

    it 'expires the possible trans if the status becomes returned' do
      expect(pt.expired_at).to eq nil
      expect(subject).to receive(:update_prediction_data).and_call_original
      subject.update(tp_status: 'returned')
      expect(pt.reload.expired_at).to_not eq nil
    end

    it 'expires the possible trans if the status becomes canceled' do
      expect(pt.expired_at).to eq nil
      expect(subject).to receive(:update_prediction_data).and_call_original
      subject.update(tp_status: 'canceled')
      expect(pt.reload.expired_at).to_not eq nil
    end
  end

  describe '#derived_transaction_name' do
    it 'returns the expected name for a sent transfer' do
      expect(subject.derived_transaction_name).to eq(
        'added check to Available to Spend'
      )
    end

    it 'returns the expected name for a returned transfer' do
      subject.status = 'returned'
      expect(subject.derived_transaction_name).to eq(
        'returned check to Available to Spend'
      )
    end
  end
end
