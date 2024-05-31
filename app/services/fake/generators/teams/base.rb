module Fake
  module Generators
    module Teams
      class Base
        DEFAULT_PASSWORD = 'Test1234'

        def email_domain
          not_team_member ? 'test.com' : 'askzeta.com'
        end

        def random_team_name
          n =
            [
              Faker::Games::Minecraft.block,
              Faker::Games::Minecraft.mob,
              Faker::Games::DnD.monster
            ].sample(1).first.pluralize
          while n.length > 20
            n =
              [
                Faker::Games::Minecraft.block,
                Faker::Games::Minecraft.mob,
                Faker::Games::DnD.monster
              ].sample(1).first.pluralize
          end
          n
        end

        def next_email
          base = "#{email_prefix}+#{Date.today.strftime('%m%d%y')}"
          seq = base
          match = User.find_by(email: "#{seq}@#{email_domain}")
          to_return = seq
          i = 0
          while match.present?
            puts seq
            if i == 25
              seq += 'a'
              i = 0
            elsif i == 50
              seq += 'b'
              i = 0
            end

            modifier = ('a'..'z').to_a[i]
            to_return = seq + modifier
            match = User.find_by(email: "#{to_return}@#{email_domain}")
            i += 1
          end
          "#{to_return}@#{email_domain}"
        end

        def create_user(primary: false)
          User.transaction do
            info = get_fake_user_info
            identity =
              Heimdall::User.create(
                data: {
                  email: info.email,
                  phone_number: info.phone_number,
                  preferred_first_name: info.first_name,
                  legal_first_name: info.first_name,
                  last_name: info.last_name,
                  password: DEFAULT_PASSWORD
                }
              ).data
            user =
              User
                .create!(
                  email: info.email,
                  first_name: info.first_name,
                  legal_first_name: info.first_name,
                  phone_number: info.phone_number,
                  last_name: info.last_name,
                  completed_onboarding_at: Time.current,
                  user_type: primary ? 'primary' : 'partner',
                  identity_id: identity.id
                )
                .tap do |u|
                  ssn = Faker::IDNumber.valid.gsub(/^./, '1').gsub('-', '')
                  u.profile.update!(
                    ssn_token: TokenId::Ssn.tokenize(ssn).id,
                    ssn_last_4: ssn.last(4),
                    date_of_birth: 18.years.ago - 1.day,
                    street_address_1: info.street_address_1,
                    street_address_2: info.street_address_2,
                    city: info.city,
                    state: info.state,
                    zipcode: info.zipcode,
                    mailing_street_address_1: info.street_address_1,
                    mailing_street_address_2: info.street_address_2,
                    mailing_city: info.city,
                    mailing_state: info.state,
                    mailing_zipcode: info.zipcode
                  )
                end
          end
        rescue ActiveRecord
        end

        def get_fake_user_info
          first_name = Faker::Name.first_name
          last_name =
            if respond_to?(:status_to_force)
              if status_to_force == PersonApplication::MANUAL_REVIEW_STATUS
                'Review'
              elsif status_to_force == PersonApplication::DENIED_STATUS
                'Denied'
              else
                Faker::Name.last_name
              end
            else
              Faker::Name.last_name
            end
          address =
            OpenStruct.new(
              street_address_1: Faker::Address.street_address,
              street_address_2: Faker::Address.secondary_address,
              city: Faker::Address.city.first(18),
              state: 'CA',
              zipcode: '90210'
            )
          phone_number = Faker::PhoneNumber.cell_phone_in_e164.last(10)
          while phone_number.first == '1'
            phone_number = Faker::PhoneNumber.cell_phone_in_e164.last(10)
          end
          OpenStruct.new(
            email: next_email,
            first_name: first_name,
            last_name: last_name,
            phone_number: phone_number,
            street_address_1: address.street_address_1,
            street_address_2: address.street_address_2,
            city: address.city,
            state: address.state,
            zipcode: address.zipcode
          )
        end

        def poll_for_approval
          count = 10

          while count > 0 && account_application&.reload&.account.blank?
            sleep 6
            AccountApplications::Updaters::Tp::Default.new(
              account_application: account_application
            ).process

            count -= 1
          end

          account_application.account.presence
        end

        def create_team
          @teams =
            begin
              creator =
                ::Teams::Creator.new(
                  members: users,
                  name: name,
                  creator: users.first
                )
              creator.create
              [creator.result]
            end
        end
      end
    end
  end
end
