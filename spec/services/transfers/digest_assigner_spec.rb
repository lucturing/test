require 'rails_helper'

RSpec.describe Transfers::DigestAssigner do
  let(:user) { create(:user, :with_partner, :with_account) }
  let(:transfer) do
    create(
      :transfer,
      from: create(:counterparty, creator: user),
      to: user.main_account,
      amount_in_cents: 10,
      process_on: Time.now.utc,
      processed_at: Time.now.utc,
      status: 'sent',
      creator: user
    )
  end

  subject { described_class.new(transfer: transfer) }

  it 'it expects an argument' do
    expect { described_class.new }.to raise_error ArgumentError
    expect { subject }.to_not raise_error
  end

  describe '#process' do
    it 'creates a digest and assigns the transfer to it' do
      expect { subject.process }.to change(TransferDigest, :count).by(1)
      expect(subject.transfer_digest.obj_ids).to eq [transfer.id.to_s]
      expect(subject.transfer_digest.user).to eq user
      expect(subject.transfer_digest.process_date).to eq transfer.process_on
    end

    it 'appends the transfer id to an existing digest' do
      digest =
        TransferDigest.create(
          process_date: Date.current,
          user: user,
          obj_ids: [1000]
        )
      expect { subject.process }.to_not change(TransferDigest, :count)
      expect(digest.reload.obj_ids).to eq ['1000', transfer.id.to_s]
    end

    context 'with a paysomeone transfer' do
      let(:transfer) do
        create(
          :transfer,
          from: create(:counterparty, creator: user),
          to: user.main_account,
          amount_in_cents: 10,
          process_on: Time.now.utc,
          processed_at: Time.now.utc,
          status: 'sent',
          context: PaySomeone::Query::CONTEXT,
          creator: user
        )
      end

      it 'creates a digest per account user and assigns the transfer to it' do
        expect { subject.process }.to change(PaymentDigest, :count).by(2)

        expect(user.payment_digests.flat_map(&:payments).map(&:to_h)).to eq [
             Payment.new(payment: transfer).to_h
           ]

        expect(
          user
            .onboarding_partner
            .payment_digests
            .flat_map(&:payments)
            .map(&:to_h)
        ).to eq [Payment.new(payment: transfer).to_h]
      end

      it 'appends the transfer id to existing digests' do
        digest = PaymentDigest.create(process_date: Date.current, user: user)
        expect { subject.process }.to_not change(TransferDigest, :count)
        expect(digest.reload.payments.map(&:id)).to eq [transfer.id]
      end
    end
  end
end
