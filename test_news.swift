import Foundation

let apiKey = "a346d67ab9fb446bb9358b19924bfa41"
let urlString = "https://newsapi.org/v2/everything?q=mental+health+OR+anxiety&language=en&sortBy=publishedAt&apiKey=\(apiKey)"
guard let url = URL(string: urlString) else { 
    print("Invalid URL")
    exit(1)
}

var request = URLRequest(url: url)
request.setValue("RestCue/1.0", forHTTPHeaderField: "User-Agent")

let semaphore = DispatchSemaphore(value: 0)

let task = URLSession.shared.dataTask(with: request) { data, response, error in
    if let error = error {
        print("Error: \(error)")
    } else if let data = data {
        if let json = String(data: data, encoding: .utf8) {
            print("Response: \(json.prefix(100))")
        }
    }
    semaphore.signal()
}
task.resume()
semaphore.wait()
