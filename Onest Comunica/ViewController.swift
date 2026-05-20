//
//  ViewController.swift
//  Onest Comunica
//
//  Created by Miguel Maldonado Clemente on 16/07/20.
//  Copyright © 2020 Miguel Maldonado Clemente. All rights reserved.
//

import Foundation

import UIKit
import WebKit
import Firebase
////import JitsiMeet

final class ViewController: UIViewController, SidebarViewDelegate, UISearchResultsUpdating {
    
    // MARK: - Outlets
    @IBOutlet weak var backButton: UIBarButtonItem!
    @IBOutlet weak var forwardButton: UIBarButtonItem!
    @IBOutlet weak var ActivityIndicator: UIActivityIndicatorView!
    
    //TODOJM: fileprivate var jitsiMeetView: JitsiMeetView?
    
    // MARK: - Private
    private var searchBar = UISearchBar()
    private var webView: WKWebView!
    private let refreshControl = UIRefreshControl()
    private let baseUrl = "https://intranet.onestcloud.mx"
    //https://onest.servehttp.com/OnestProf#config.disableDeepLinking=true
    private let searchPath = "/search?SearchForm[keyword]="
    private let dashboardPath = "/dashboard"
    private let notificationsPath = "/notification/overview"
    private let spacesPath = "/user/account" // /directory/spaces"
    private let mailPath = "/mail/mail/index"
    private let accountPath = "/user/account"
    private let tareasPath = "/tasks/global"
    private let roomPath = "/jitsi-meet/room?mobile=true"
    private let logoutPath = "/user/auth/logout"
    private let calendarPath = "/calendar/global/index"
    private let settingsPath = "/user/account/edit-settings"
    private let searchController = UISearchController(searchResultsController:nil)
    
    var sidebarView: SidebarView!
    var blackScreen: UIView!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = "Home"
        self.navigationController?.isToolbarHidden = false
        self.navigationController?.hidesBarsWhenKeyboardAppears = false
        
        let editImage    = UIImage(systemName: "text.justify")!
        _  = UIImage(systemName: "magnifyingglass")!
        
        let btnMenu = UIBarButtonItem(image: editImage, style: .plain, target: self, action: #selector(btnMenuAction))
           btnMenu.tintColor=UIColor(red: 54/255, green: 55/255, blue: 56/255, alpha: 1.0)
           self.navigationItem.leftBarButtonItem = btnMenu
           
           sidebarView=SidebarView(frame: CGRect(x: 0, y: 0, width: 0, height: self.view.frame.height))
           sidebarView.delegate=self
           sidebarView.layer.zPosition=100
           self.view.isUserInteractionEnabled=true
           self.navigationController?.view.addSubview(sidebarView)
       
        let homeImage    = UIImage(systemName: "ellipsis.circle.fill")!
        let notImage  = UIImage(systemName: "bell.fill")!
        let spaceImage  = UIImage(systemName: "rectangle.stack.fill")!
       
        
        var items = [UIBarButtonItem]()
        let spacer   = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: self, action: nil)
        let home   = UIBarButtonItem(image: homeImage,  style: .plain, target: self, action: #selector(didTapHome))
        let notificaciones = UIBarButtonItem(image: notImage,  style: .plain, target: self, action: #selector(didTapNotifications))
        let espacios = UIBarButtonItem(image: spaceImage,  style: .plain, target: self, action: #selector(didTapSpaces))
        items.append(espacios)
        items.append(spacer)
        items.append(home)
        items.append(spacer)
        items.append(notificaciones)
        self.setToolbarItems(items, animated: true)
        
        // Navigation buttons
//        backButton.isEnabled = false
//        forwardButton.isEnabled = false
        
        // Search bar
        //searchBar.delegate = self
        searchController.hidesNavigationBarDuringPresentation = false
        searchController.searchResultsUpdater = self
        self.navigationItem.titleView = searchController.searchBar
        //self.navigationItem.searchController = searchController
        //self.searchController.searchBar.becomeFirstResponder() //delegate = self //.titleView = searchBar
        //searchBar.delegate = self
        
        
        // Web view
        let webViewPrefs = WKPreferences()
        webViewPrefs.javaScriptEnabled = true
        webViewPrefs.javaScriptCanOpenWindowsAutomatically = true
        let webViewConf = WKWebViewConfiguration()
        if #available(iOS 13.0, *) {
           /**
                       In iOS 13 and above WKWebViews in iPad has the ability to render desktop versions of web pages.
                       One of the properties they change to support this is the User-Agent.
                       Therefore forcing the WKWebView to load the mobile version.
           */
           let pref = WKWebpagePreferences.init()
           pref.preferredContentMode = .mobile
           pref.allowsContentJavaScript = true
           webViewConf.defaultWebpagePreferences = pref
        }
        webViewConf.preferences = webViewPrefs
        let userContentController = WKUserContentController()
        userContentController.add(self, name: "callbackHandler")
        userContentController.add(self, name: "callbackHandlerJitsi")
        webViewConf.userContentController = userContentController
        
        webView = WKWebView(frame: view.frame, configuration: webViewConf)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.scrollView.keyboardDismissMode = .onDrag
        webView.isUserInteractionEnabled = true
        
        webView.translatesAutoresizingMaskIntoConstraints=false
        view.addSubview(webView)
        webView.navigationDelegate = self
        
        
        // Refresh control
        refreshControl.addTarget(self, action: #selector(reload), for: .valueChanged)
        webView.scrollView.addSubview(refreshControl)
        view.bringSubviewToFront(refreshControl)
        
        blackScreen=UIView(frame: self.view.bounds)
        blackScreen.backgroundColor=UIColor(white: 0, alpha: 0.5)
        blackScreen.isHidden=true
        self.navigationController?.view.addSubview(blackScreen)
        blackScreen.layer.zPosition=99
        let tapGestRecognizer = UITapGestureRecognizer(target: self, action: #selector(blackScreenTapAction(sender:)))
        blackScreen.addGestureRecognizer(tapGestRecognizer)
        // Load url
        load(url: dashboardPath)
        //searchBar.text = ""
        NotificationCenter.default.addObserver(self, selector: #selector(self.PushReceiver), name: NSNotification.Name(rawValue: "PushReceived"), object: nil)
        
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
        ])
    }
    
    
    
    
    //When post notification then below method is called.
    @objc func PushReceiver(notifi: NSNotification)
    {
        let userInfo = notifi.userInfo

        if(userInfo != nil){
            if (  userInfo?["YOUR_CUSTOM_URL"] as? String ) != nil {
                let url = (userInfo?["YOUR_CUSTOM_URL"] as? String)!
                print( "aqui en el observer:::" + url )
                load(url: url)
            }else {
                print("No go observer")
            }
        }
    }

    func updateSearchResults(for searchController: UISearchController)
    {
      
        search(url: searchController.searchBar.text ?? "")
    }
    
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String){
        search(url: searchText)
    }
    
    
    @objc func btnMenuAction() {
        blackScreen.isHidden=false
        UIView.animate(withDuration: 0.3, animations: {
            self.sidebarView.frame=CGRect(x: 0, y: 0, width: 250, height: self.sidebarView.frame.height)
        }) { (complete) in
            self.blackScreen.frame=CGRect(x: self.sidebarView.frame.width, y: 0, width: self.view.frame.width-self.sidebarView.frame.width, height: self.view.bounds.height+100)
        }
    }

    @objc func blackScreenTapAction(sender: UITapGestureRecognizer) {
          blackScreen.isHidden=true
          blackScreen.frame=self.view.bounds
          UIView.animate(withDuration: 0.3) {
              self.sidebarView.frame=CGRect(x: 0, y: 0, width: 0, height: self.sidebarView.frame.height)
          }
    }
    
    @objc private func didTapMenuButton(){
        
    }
    
    @objc private func didTapSpaces(){
        load(url: spacesPath)
        //searchBar.text = ""
    }
    
    @objc private func didTapHome(){
        load(url: dashboardPath)
        //searchBar.text = ""
    }
    
    @objc private func didTapNotifications(){
        load(url: notificationsPath )
        //searchBar.text = ""
    }
    
    @IBAction func backButtonAction(_ sender: Any) {
        webView.goBack()
    }
    
    @IBAction func forwardButtonAction(_ sender: Any) {
        webView.goForward()
    }
    
    // MARK: - Private methods
    private func search(url: String) {
        
        var urlToLoad =  URL(string: "\(self.baseUrl)\(url)")!
        /*if let url = URL(string: url), UIApplication.shared.canOpenURL(url) {
            urlToLoad = url
        } else {
            //urlToLoad = URL(string: "\(baseUrl)\(searchPath)\(url)")!
            urlToLoad = URL(string: "\(baseUrl)\(url)")!
        }*/
        urlToLoad = URL(string: "\(self.baseUrl)\(self.searchPath)\(url)")!
        let request = URLRequest(url: urlToLoad,cachePolicy: URLRequest.CachePolicy.useProtocolCachePolicy, timeoutInterval: 5)
        webView.load(request)
        
        URLSession.shared.dataTask(with: request)
                { (data, response, error) in
                    if let error = error as NSError?
                    {
                        NSLog("--------------------------------------------------------")
                        NSLog("task transport error %@ / %d", error.domain, error.code)
                        NSLog("--------------------------------------------------------")

                        print("--------------------------------------------------------")
                        print("task transport error \(error.domain) / \(error.code)")
                        print("--------------------------------------------------------")
                        
                        if error.code == -1001 { // TIMED OUT:
                           
                            self.webView.load(NSURLRequest(url: NSURL(fileURLWithPath: Bundle.main.path(forResource: "timeout", ofType: "html", inDirectory: "html")!) as URL) as URLRequest)

                        } else if error.code == -1003 { // SERVER CANNOT BE FOUND
                            self.webView.stopLoading()

                        } else if error.code == -1100 { // URL NOT FOUND ON SERVER
                            self.webView.stopLoading()

                        } else if error.code == -1009 { // URL NOT FOUND ON SERVER
                           
                            self.webView.load(NSURLRequest(url: NSURL(fileURLWithPath: Bundle.main.path(forResource: "timeout", ofType: "html", inDirectory: "html")!) as URL) as URLRequest)
                        }
                        
                        return
                    }
                    let response = response as! HTTPURLResponse
                    let data = data!
                    NSLog("~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")
                    NSLog("task finished with status %d, bytes %d", response.statusCode, data.count)
                    NSLog("~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")
                    
                    print("~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")
                    print("task finished with status \(response.statusCode), \(data.count) bytes")
                    print("~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")

                }.resume()
        
        
        self.searchBar.text = ""
        
    }
    
    private func load(url: String) {
        
        var urlToLoad: URL!
        /*if let url = URL(string: url), UIApplication.shared.canOpenURL(url) {
            urlToLoad = url
        } else {
            //urlToLoad = URL(string: "\(baseUrl)\(searchPath)\(url)")!
            urlToLoad = URL(string: "\(baseUrl)\(url)")!
        }*/
        urlToLoad = URL(string: "\(self.baseUrl)\(url)")!
        let request = URLRequest(url: urlToLoad,cachePolicy: URLRequest.CachePolicy.useProtocolCachePolicy, timeoutInterval: 5)
        NSLog("~~~~~~~~~~~~~~~~~~~~~~~~~~~iniciando~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")
        NSLog("~~~~~~~~~~~~~~~~~~~~~~~~~~~iniciando~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")
        webView.load(request)
        NSLog("~~~~~~~~~~~~~~~~~~~~~~~~~~~iniciando~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")
        NSLog("~~~~~~~~~~~~~~~~~~~~~~~~~~~iniciando~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")
        //var request = URLRequest(url: urlToLoad,cachePolicy: .reloadIgnoringLocalAndRemoteCacheData,timeoutInterval: 160)
        //webView.load(request)
        
        URLSession.shared.dataTask(with: request)
                { (data, response, error) in
                    if let error = error as NSError?
                    {
                        NSLog("--------------------------------------------------------")
                        NSLog("task transport error %@ / %d", error.domain, error.code)
                        NSLog("--------------------------------------------------------")

                        print("--------------------------------------------------------")
                        print("task transport error \(error.domain) / \(error.code)")
                        print("--------------------------------------------------------")
                        
                        if error.code == -1001 { // TIMED OUT:
                           
                            self.webView.load(NSURLRequest(url: NSURL(fileURLWithPath: Bundle.main.path(forResource: "timeout", ofType: "html", inDirectory: "html")!) as URL) as URLRequest)

                        } else if error.code == -1003 { // SERVER CANNOT BE FOUND
                            self.webView.stopLoading()

                        } else if error.code == -1100 { // URL NOT FOUND ON SERVER
                            self.webView.stopLoading()

                        } else if error.code == -1009 { // URL NOT FOUND ON SERVER
                           
                            self.webView.load(NSURLRequest(url: NSURL(fileURLWithPath: Bundle.main.path(forResource: "timeout", ofType: "html", inDirectory: "html")!) as URL) as URLRequest)
                        }
                        
                        return
                    }
                    let response = response as! HTTPURLResponse
                    let data = data!
                    NSLog("~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")
                    NSLog("task finished with status %d, bytes %d", response.statusCode, data.count)
                    NSLog("~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")
                    
                    print("~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")
                    print("task finished with status \(response.statusCode), \(data.count) bytes")
                    print("~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")

                }.resume()
        
        
        searchBar.text = ""
        
      
        
        //print(self.baseUrl)
    }
    
    @objc private func reload() {
        webView.reload()
    }
    
    func sidebarDidSelectRow(row: Row) {
        blackScreen.isHidden=true
        blackScreen.frame=self.view.bounds
        UIView.animate(withDuration: 0.3) {
            self.sidebarView.frame=CGRect(x: 0, y: 0, width: 0, height: self.sidebarView.frame.height)
        }
        switch row {
        case .editProfile:
            print("editp")
            //let vc= EditProfileVC()
            //self.navigationController?.pushViewController(vc, animated: true)
        case .messages:
            load(url: self.accountPath)
        case .contact:
            load(url: self.mailPath)
        case .settings:
            load(url: self.tareasPath)
        case .history:
            load(url: self.calendarPath)
        case .help:
            load(url: self.settingsPath)
        /*case .room:
            load(url: self.roomPath)*/
        case .signOut:
            load(url: self.logoutPath)
        case .none:
            break
            //        default:  //Default will never be executed
            //            break
        }
    }
    
    fileprivate func cleanUp() {
        /*TODOJM: if(jitsiMeetView != nil) {
              dismiss(animated: true, completion: nil)
              jitsiMeetView = nil
          }*/
      }
    
}



/*extension ViewController: UISearchResultsUpdating{
    func updateSearchResults(for searchController: UISearchController){
        
        
        search(url: searchController.searchBar.text ?? "")
        searchController.searchBar.text = ""
    }
}*/
// MARK: - UISearchBarDelegate
/*extension ViewController: UISearchBarDelegate {
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        
        searchBar.endEditing(true)
        search(url: searchBar.text ?? "")
        searchBar.text = ""
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = ""
        searchBar.resignFirstResponder()
        
    }
    
}*/

/*TODOJM: extension ViewController: JitsiMeetViewDelegate {
    func conferenceTerminated(_ data: [AnyHashable : Any]!) {
        cleanUp()
    }
}*/

extension ViewController: WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == "callbackHandlerJitsi", let messageBodyj = message.body as? String {
            struct ConfigJitsi: Decodable {
                var url : String
                var room : String
            }
            do{

            let jsonDataj = messageBodyj.data(using: .utf8)!
            let decoderj = JSONDecoder()
            let configj = try decoderj.decode(ConfigJitsi.self, from: jsonDataj)
            print(configj.url)
            print(configj.room)
            
            print("iniciar video ::::"+messageBodyj)
            // create and configure jitsimeet view
                /*TODOJM: let jitsiMeetView = JitsiMeetView()
                   jitsiMeetView.delegate = self
                   self.jitsiMeetView = jitsiMeetView
                   let options = JitsiMeetConferenceOptions.fromBuilder { (builder) in
                       builder.welcomePageEnabled = false
                    builder.room = configj.room
                    builder.serverURL = URL(string: configj.url);
                   }
                           
                   // setup view controller
                   let vc = UIViewController()
                   vc.modalPresentationStyle = .fullScreen
                   vc.view = jitsiMeetView
                   
                   // join room and display jitsi-call
                   jitsiMeetView.join(options)
                   present(vc, animated: true, completion: nil)*/
            } catch {
                print("Unexpected error: \(error).")
            }
        }
        if message.name == "callbackHandler", let messageBody = message.body as? String {
            //print("aqui:::"+messageBody)
            
            struct Alertas: Decodable {
                var `default`: [String]
                var hasGroup : Bool
                var status   : Int
                var grupos   : [String]
                var spaces   : [String]
                var removeTopics   : [String]
                var fecha    : String
                var flag     : String
                var removeAll: String
            }
            do {
                let jsonData = messageBody.data(using: .utf8)!
                let decoder = JSONDecoder()
                let alertas = try decoder.decode(Alertas.self, from: jsonData)
                print(alertas.default)
                print(alertas.grupos)
                print(alertas.spaces)
                print(alertas.removeAll)
                
                for defa in alertas.default {
                    Messaging.messaging().subscribe(toTopic: defa){ error in
                        if error == nil{
                            print("Subscribed to topic")
                        }
                        else{
                            print("Not Subscribed to topic")
                        }
                    }
                }
                for grupo in alertas.grupos {
                    Messaging.messaging().subscribe(toTopic: grupo){ error in
                        if error == nil{
                            print("Subscribed to topic")
                        }
                        else{
                            print("Not Subscribed to topic")
                        }
                    }
                }
                
                for space in alertas.spaces {
                    Messaging.messaging().subscribe(toTopic: space){ error in
                        if error == nil{
                            print("Subscribed to topic")
                        }
                        else{
                            print("Not Subscribed to topic")
                        }
                    }
                }
        
                for remove in alertas.removeTopics {
                        Messaging.messaging().unsubscribe(fromTopic: remove){ error in
                            if error == nil{
                                print("Not Subscribed to topic")
                            }
                            else{
                                print("Still Subscribed to topic")
                            }
                        }
                 }
                
            } catch {
                print("Unexpected error: \(error).")
            }
        }
    }
}

// MARK: - WKNavigationDelegate
extension ViewController: WKNavigationDelegate {
    
    // Finish
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        
        refreshControl.endRefreshing()
        //backButton.isEnabled = webView.canGoBack
        //forwardButton.isEnabled = webView.canGoForward
        view.bringSubviewToFront(refreshControl)
        
    }
    
    // Start
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        
        refreshControl.beginRefreshing()
        searchBar.text = webView.url?.absoluteString
    }
    
    // Error
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        
        refreshControl.endRefreshing()
        //refreshControl.beginRefreshing()
        view.bringSubviewToFront(refreshControl)
    }
    
    
    /*func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if navigationAction.request.timeoutInterval != 720 {
            var urlRequest = navigationAction.request
            urlRequest.timeoutInterval = 720
            decisionHandler(.cancel)
            webView.load(urlRequest)
        } else {
            decisionHandler(.allow)
        }
    }*/
    
    /*func webView(webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: NSError) {
            print("==================================> \(error.code)")
            if error.code == -1001 { // TIMED OUT:

                // create the alert
                       let alert = UIAlertController(title: "Error", message: "Time out", preferredStyle: UIAlertController.Style.alert)

                       // add an action (button)
                       alert.addAction(UIAlertAction(title: "OK", style: UIAlertAction.Style.default, handler: nil))

                       // show the alert
                       self.present(alert, animated: true, completion: nil)

            } else if error.code == -1003 { // SERVER CANNOT BE FOUND

                // create the alert
                       let alert = UIAlertController(title: "Error", message: "Servidor no disponible.", preferredStyle: UIAlertController.Style.alert)

                       // add an action (button)
                       alert.addAction(UIAlertAction(title: "OK", style: UIAlertAction.Style.default, handler: nil))

                       // show the alert
                       self.present(alert, animated: true, completion: nil)

            } else if error.code == -1100 { // URL NOT FOUND ON SERVER

                // create the alert
                       let alert = UIAlertController(title: "Error", message: "Direcciòn no encontrada.", preferredStyle: UIAlertController.Style.alert)

                       // add an action (button)
                       alert.addAction(UIAlertAction(title: "OK", style: UIAlertAction.Style.default, handler: nil))

                       // show the alert
                       self.present(alert, animated: true, completion: nil)

            } else if error.code == -1009 { // URL NOT FOUND ON SERVER
                
                // create the alert
                       let alert = UIAlertController(title: "Error", message: "Direcciòn no encontrada.", preferredStyle: UIAlertController.Style.alert)

                       // add an action (button)
                       alert.addAction(UIAlertAction(title: "OK", style: UIAlertAction.Style.default, handler: nil))

                       // show the alert
                       self.present(alert, animated: true, completion: nil)

            }
        }*/
    
}


