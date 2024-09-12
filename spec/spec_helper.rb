shared_context_path = File.join(__dir__, 'support', 'shared_contexts', '*.rb')
Dir[shared_context_path].each { |file| require file }

RSpec.configure do |config|
  config.run_all_when_everything_filtered = true
  config.filter_run focus: true

  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    # Prevents you from mocking or stubbing a method that does not exist on
    # a real object. This is generally recommended, and will default to
    # `true` in RSpec 4.
    mocks.verify_partial_doubles = true
  end

  # This option will default to `:apply_to_host_groups` in RSpec 4 (and will
  # have no way to turn it off -- the option exists only for backwards
  # compatibility in RSpec 3). It causes shared context metadata to be
  # inherited by the metadata hash of host groups and examples, rather than
  # triggering implicit auto-inclusion in groups with matching metadata.
  config.shared_context_metadata_behavior = :apply_to_host_groups

  if config.files_to_run.one?
    # Use the documentation formatter for detailed output,
    # unless a formatter has already been configured
    # (e.g. via a command-line flag).
    config.default_formatter = 'doc'
  end

  # Print the 10 slowest examples and example groups at the
  # end of the spec run, to help surface which specs are running
  # particularly slow.
  # config.profile_examples = 10

  # Run specs in random order to surface order dependencies. If you find an
  # order dependency and want to debug it, you can fix the order by providing
  # the seed, which is printed after each run.
  #     --seed 1234
  config.order = :random

  # Seed global randomization in this process using the `--seed` CLI option.
  # Setting this allows you to use `--seed` to deterministically reproduce
  # test failures related to randomization by passing the same `--seed` value
  # as the one that triggered the failure.
  Kernel.srand config.seed

  config.define_derived_metadata(file_path: %r{/spec/}) do |metadata|
    # do not overwrite type if it's already set
    next if metadata.key?(:type)

    match = metadata[:location].match(%r{/spec/([^/]+)/})
    metadata[:type] = match[1].singularize.to_sym
  end
end

RSpec::Matchers.define :be_a_valid_uuid do
  match do |string|
    string.match?(/\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i)
  end

  failure_message do |string|
    "expected #{string} to be a valid UUID, but it is invalid"
  end

  failure_message_when_negated do |string|
    "expected #{string} not to be a valid UUID, but it is valid"
  end

  description { 'a valid v4 UUID' }
end

RSpec::Matchers.define :contain_link do |expected|
  match do |nokogiri_structure|
    nokogiri_structure
      .search('a')
      .any? do |link|
        link.attributes['href'].value.ends_with?(expected[:path]) &&
          link.attributes['title'].value.match?(expected[:title])
      end
  end

  failure_message do |nokogiri_structure|
    links =
      nokogiri_structure
      .search('a')
      .map do |link|
        "href: #{link.attributes['href']&.value || 'N/A'}, title: #{link.attributes['title']&.value || 'N/A'}"
      end
    "expected Nokogiri.HTML instance to contain a link with href ending in '#{expected[:path]}' and title '#{expected[:title]}'. Found: \n#{links.join("\n")}"
  end

  description do
    "a link with href ending in #{expected[:path]} and title #{expected[:title]}"
  end
end

RSpec::Matchers.alias_matcher :a_valid_uuid, :be_a_valid_uuid

# helper methods
def mock_basic_auth(username, password)
  request.env['HTTP_AUTHORIZATION'] =
    ActionController::HttpAuthentication::Basic.encode_credentials(
      username,
      password
    )
end

def mock_env_key(*args)
  key_value_hash = if args.length == 1
                     args.first
                   else
                     { args[0] => args[1] }
                   end

  allow(ENV).to receive(:fetch) do |k, default|
    if key_value_hash.key?(k)
      key_value_hash[k]
    else
      default
    end
  end
end
