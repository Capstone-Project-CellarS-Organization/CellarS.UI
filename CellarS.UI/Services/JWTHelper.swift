//
//  JWTHelper.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2025-11-14.
//

import Foundation

  

enum JWTHelper {
    static func decodePayload(_ jwt: String) -> [String: Any]? {
        let segments = jwt.split(separator: ".")
        
        guard segments.count >= 2 else { return nil }

        let payloadSegment = String(segments[1])
  
        var base64 = payloadSegment
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while base4(base64.count) != 0 {
            base64.append("=")
        }

        guard let data = Data(base64Encoded: base64) else { return nil }
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return object
    }
    
    
    // commit

    private static func base4(_ n: Int) -> Int {
        return n % 4
    }

}
