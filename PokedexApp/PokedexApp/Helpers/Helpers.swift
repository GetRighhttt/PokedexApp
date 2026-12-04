//
//  Helpers.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 11/23/22.
//

import Foundation

/// Decodes the bundled catalogue and supports callback-based downloads for older call sites.
///
/// - Author: Stefan Bayne
/// - Since: 2022-11-23
extension Bundle {
    /// Requires valid JSON in the app bundle and traps if the resource is missing or invalid.
    func decode<T:Decodable>(file: String) -> T {
        
        guard let url = self.url(forResource: file, withExtension: nil) else {
            fatalError("File \(file) not found in bundle.")
        }
        
        guard let data = try? Data(contentsOf: url) else {
            fatalError("Could not load \(file) from bundle.")
        }
        
        let decoder = JSONDecoder()
        guard let loadedData = try? decoder.decode(T.self, from: data) else {
            fatalError("Not able to decode \(file).")
        }
        
        return loadedData
    }

    func fetchData<T: Decodable>(url: String, model: T.Type,
                                 completion: @escaping(T) ->(),
                                 failure: @escaping(Error) -> ()) {
        
        guard let url = URL(string: url) else {return}
        
        URLSession.shared.dataTask(with: url) { (data, response, error) in
            guard let data = data else {
                if let error = error {
                    failure(error)
                }
                return
            }
            
            do {
                let serverData = try JSONDecoder().decode(T.self, from: data)
                completion(serverData)
            } catch {
                failure(error)
            }
        }.resume()
    }
}
