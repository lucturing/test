module Box
  class Downloader
    SOURCE_PATH = '/Users/Kevin/Downloads/sorted.json'
    OUTPUT_FOLDER_PATH = '/Users/Kevin/Downloads/box-mr'

    attr_reader :empty_folders, :completed

    def initialize
      @empty_folders = []
      @completed = []
      `touch #{OUTPUT_FOLDER_PATH}/completed.json`
      `touch #{OUTPUT_FOLDER_PATH}/empty_folders.json`
    end

    def folder_list
      @folder_list ||= JSON.parse(File.read(SOURCE_PATH))
    end

    def client
      @client ||= Vault::Client.new.box_folder_api.client
    end

    def completed_ids
      @completed_ids ||= JSON.parse(File.read("#{OUTPUT_FOLDER_PATH}/completed.json")).map do |folder|
        folder['id']
      end
    rescue StandardError
      []
    end

    def empty_ids
      @empty_ids ||= JSON.parse(File.read("#{OUTPUT_FOLDER_PATH}/empty_folders.json")).map do |folder|
        folder['id']
      end
    rescue StandardError
      []
    end

    def dont_process_ids
      @dont_process_ids ||= completed_ids + empty_ids
    end

    def processable_list
      @processable_list ||= folder_list.reject do |folder|
        folder['id'].in?(dont_process_ids)
      end
    end

    def process(lower: nil, upper: nil)
      total = folder_list.count
      to_do = processable_list.count
      current = 0

      folder_list.each do |folder|
        current += 1
        next if upper && current >= upper # 10_000
        next if lower && current < lower # 4130

        puts ''
        puts '*****************'
        puts ''
        puts "Processing #{current}/#{to_do} of #{total}"
        puts ''
        puts '*****************'
        puts ''

        response = client.get(resource: "/2.0/folders/#{folder['id']}/items")

        if response.data.total_count == 0
          empty_folders << folder
          next
        end

        location = "#{OUTPUT_FOLDER_PATH}/#{folder['id']}-#{folder['name']}"
        `mkdir -p "#{location}"`

        response.data.entries.each do |item|
          url = "https://api.box.com/2.0/files/#{item['id']}/content"
          token = Caching::SimpleValue.new(:box_token).value
          file_path = "#{location}/#{item['name']}"
          cmd = "curl -o \"#{file_path}\" -L \"#{url}\" -H \"Authorization: Bearer #{token}\""
          `#{cmd}`
        end

        completed << folder
      end
    rescue StandardError => e
      puts e.inspect
    ensure
      existing_completed = begin
        JSON.parse(File.read("#{OUTPUT_FOLDER_PATH}/completed.json"))
      rescue StandardError
        []
      end
      existing_empty_folders = begin
        JSON.parse(File.read("#{OUTPUT_FOLDER_PATH}/empty_folders.json"))
      rescue StandardError
        []
      end
      completed = existing_completed + completed
      empty_folders = existing_empty_folders + empty_folders
      File.write("#{OUTPUT_FOLDER_PATH}/completed.json",
                 completed.to_json)
      File.write("#{OUTPUT_FOLDER_PATH}/empty_folders.json",
                 empty_folders.to_json)
    end
  end
end
