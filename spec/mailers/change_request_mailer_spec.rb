require 'rails_helper'

RSpec.describe ChangeRequestMailer, type: :mailer do
  let(:user) { create :user }

  describe '#reminder' do
    let(:request) { create :info_change_request, :pending, user: user }
    let(:mail) { described_class.reminder(request: request) }
    it 'renders the headers' do
      expect(mail.subject).to eq('We need some more information')
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      body = Nokogiri.HTML(mail.body.encoded)
      paragraphs = body.search('#body-content p').to_a.join("\n")

      expect(body).to contain_link(
        { path: '/update_address', title: 'Profile settings' }
      )

      expect(paragraphs).to eq <<~BODY.chomp
        Hi #{user.first_name},
        For us to update your address, we will need to verify it. You can upload the documentation needed from your profile settings in the Zeta app. If you have any questions, feel free to message your Concierge in the app.
        Cheers,Your Zeta Concierge
      BODY
    end
  end

  describe '#submitted' do
    let(:legal_address) { build :address }
    let(:mailing_address) { build :address }
    let(:new_address) { build :address }
    let!(:profile) do
      user.profile.tap do |p|
        p.update(
          street_address_1: legal_address.street_line_1,
          street_address_2: legal_address.street_line_2,
          city: legal_address.city,
          state: legal_address.state,
          zipcode: legal_address.postal_code,
          mailing_street_address_1: mailing_address.street_line_1,
          mailing_street_address_2: mailing_address.street_line_2,
          mailing_city: mailing_address.city,
          mailing_state: mailing_address.state,
          mailing_zipcode: mailing_address.postal_code
        )
      end
    end
    let(:request) do
      create :info_change_request,
             :submitted,
             user: user,
             apply_to: %w[legal mailing],
             street_address_1: new_address.street_line_1,
             street_address_2: new_address.street_line_2,
             city: new_address.city,
             state: new_address.state,
             zipcode: new_address.postal_code,
             mailing_street_address_1: new_address.street_line_1,
             mailing_street_address_2: new_address.street_line_2,
             mailing_city: new_address.city,
             mailing_state: new_address.state,
             mailing_zipcode: new_address.postal_code
    end

    let(:mail) { described_class.submitted(request: request) }

    it 'renders the headers' do
      expect(mail.subject).to eq(
        "We've received a request to update your personal information"
      )
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      body = Nokogiri.HTML(mail.body.encoded)
      paragraphs = body.search('#body-content p').to_a.join("\n")

      expect(paragraphs).to eq <<~BODY.chomp
        Hi #{user.first_name},
        You have successfully submitted a request to update your legal and mailing addresses. Here's additional information on the request:
        Previous legal address:
        New legal address:
        #{legal_address.street_line_1}#{legal_address.street_line_2}
        #{legal_address.city} #{legal_address.state}
        #{legal_address.postal_code}
        #{new_address.street_line_1}#{new_address.street_line_2}
        #{new_address.city} #{new_address.state}
        #{new_address.postal_code}
        Previous mailing address:
        New mailing address:
        #{mailing_address.street_line_1}#{mailing_address.street_line_2}
        #{mailing_address.city} #{mailing_address.state}
        #{mailing_address.postal_code}
        #{new_address.street_line_1}#{new_address.street_line_2}
        #{new_address.city} #{new_address.state}
        #{new_address.postal_code}
        We'll review your documentation and process the update within 1 business day. If you have any questions, or did not request this change, please contact your Concierge within the Zeta app immediately.
        Cheers,Your Zeta Concierge
      BODY
    end
  end
end
