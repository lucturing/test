require 'rails_helper'

RSpec.describe WireMailer, type: :mailer do
  let(:user) { create :user, :with_account }
  let(:account) { user.accounts.first }
  let(:counterparty) { create :counterparty, :wire, creator: user }

  let(:body) { Nokogiri.HTML(mail.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end

  describe '#wire_created' do
    let(:wire) do
      create :transfer,
             :wire,
             :paysomeone,
             amount_in_cents: 2500,
             notes: 'buying ur moms house',
             creator: user,
             from: from,
             to: counterparty
    end

    let(:mail) { described_class.wire_created(transfer: wire, user: user) }

    context 'from an account' do
      let(:from) { account }

      it 'renders the headers' do
        expect(mail).to have_attributes(
          subject: 'Your wire is under review',
          to: [user.email],
          from: ['concierge@askzeta.com']
        )
      end

      it 'renders the copy' do
        expected = <<~BODY.chomp
        Hi #{user.first_name},
        You’ve requested we send out a wire on your behalf. As a security precaution, your payment is in review and your Concierge will call you soon to confirm the details. We’ll use the number provided within your profile.
        Amount: $25.00
        From: Account *****1111
        To: #{counterparty.name}
        Purpose: #{wire.notes}
        Status: Under review
        If this wire was not initiated by you, please let us know immediately by contacting your Concierge in-app. We will not release this wire until we have spoken with you to confirm the transaction.
        Cheers, Zeta Concierge
        BODY
        expect(paragraphs).to eq expected
      end
    end

    context 'from a goal' do
      let(:from) { create :goal, account: account }

      it 'renders the copy' do
        expected = <<~BODY.chomp
        Hi #{user.first_name},
        You’ve requested we send out a wire on your behalf. As a security precaution, your payment is in review and your Concierge will call you soon to confirm the details. We’ll use the number provided within your profile.
        Amount: $25.00
        From: Account *****1111 Goal (#{from.name})
        To: #{counterparty.name}
        Purpose: #{wire.notes}
        Status: Under review
        If this wire was not initiated by you, please let us know immediately by contacting your Concierge in-app. We will not release this wire until we have spoken with you to confirm the transaction.
        Cheers, Zeta Concierge
        BODY
        expect(paragraphs).to eq expected
      end
    end

    context 'from a bill reserve' do
      let(:from) { create :bill_reserve, account: account }

      it 'renders the copy' do
        expected = <<~BODY.chomp
        Hi #{user.first_name},
        You’ve requested we send out a wire on your behalf. As a security precaution, your payment is in review and your Concierge will call you soon to confirm the details. We’ll use the number provided within your profile.
        Amount: $25.00
        From: Account *****1111 Bill Reserve (#{from.name})
        To: #{counterparty.name}
        Purpose: #{wire.notes}
        Status: Under review
        If this wire was not initiated by you, please let us know immediately by contacting your Concierge in-app. We will not release this wire until we have spoken with you to confirm the transaction.
        Cheers, Zeta Concierge
        BODY
        expect(paragraphs).to eq expected
      end
    end
  end

  describe '#wire_processed' do
    let(:wire) do
      create :transfer,
             :wire,
             :paysomeone,
             amount_in_cents: 2500,
             process_on: Date.current,
             processed_at: Date.current,
             creator: user,
             from: from,
             to: counterparty
    end

    let(:mail) { described_class.wire_processed(transfer: wire, user: user) }

    context 'from an account' do
      let(:from) { account }

      it 'renders the headers' do
        expect(mail).to have_attributes(
          subject: 'Your wire is on the way',
          to: [user.email],
          from: ['concierge@askzeta.com']
        )
      end

      it 'renders the copy' do
        expected = <<~BODY.chomp
        Hi #{user.first_name},
        Your wire was approved and is on the way. The receiving bank may have its own review process, which could delay delivery.
        Amount: $25.00
        From: Account *****1111
        To: #{counterparty.name}
        Wire sent on: #{wire.processed_at&.strftime('%m/%d/%Y')}
        To view your account balance, log in by clicking below.
        Cheers, Zeta Concierge
        BODY
        expect(paragraphs).to eq expected
      end
    end

    context 'from a goal' do
      let(:from) { create :goal, account: account }

      it 'renders the copy' do
        expected = <<~BODY.chomp
        Hi #{user.first_name},
        Your wire was approved and is on the way. The receiving bank may have its own review process, which could delay delivery.
        Amount: $25.00
        From: Account *****1111Goal (#{from.name})
        To: #{counterparty.name}
        Wire sent on: #{wire.processed_at&.strftime('%m/%d/%Y')}
        To view your account balance, log in by clicking below.
        Cheers, Zeta Concierge
        BODY
        expect(paragraphs).to eq expected
      end
    end

    context 'from a bill reserve' do
      let(:from) { create :bill_reserve, account: account }

      it 'renders the copy' do
        expected = <<~BODY.chomp
        Hi #{user.first_name},
        Your wire was approved and is on the way. The receiving bank may have its own review process, which could delay delivery.
        Amount: $25.00
        From: Account *****1111Bill Reserve (#{from.name})
        To: #{counterparty.name}
        Wire sent on: #{wire.processed_at&.strftime('%m/%d/%Y')}
        To view your account balance, log in by clicking below.
        Cheers, Zeta Concierge
        BODY
        expect(paragraphs).to eq expected
      end
    end
  end
end
