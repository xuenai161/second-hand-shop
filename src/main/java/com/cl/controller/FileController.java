package com.cl.controller;

import java.io.File;
import java.io.FileNotFoundException;
import java.io.IOException;
import java.util.Arrays;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.UUID;
import java.util.ArrayList;

import org.apache.commons.io.FileUtils;
import org.apache.commons.lang3.StringUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.util.ResourceUtils;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import com.cl.annotation.IgnoreAuth;
import com.baomidou.mybatisplus.mapper.EntityWrapper;
import com.cl.entity.ConfigEntity;
import com.cl.entity.EIException;
import com.cl.service.ConfigService;
import com.cl.utils.R;

/**
 * 上传文件映射表
 */
@RestController
@RequestMapping("file")
@SuppressWarnings({"unchecked","rawtypes"})
public class FileController{
	@Autowired
    private ConfigService configService;

    private File resolveExistingFile(String normalizedFileName) {
        List<File> candidateDirs = new ArrayList<>();
        try {
            File classpathStatic = new File(ResourceUtils.getURL("classpath:static").getPath());
            if (classpathStatic.exists()) {
                candidateDirs.add(new File(classpathStatic, "file"));
            }
        } catch (Exception ignored) {
        }
        File cwd = new File("").getAbsoluteFile();
        candidateDirs.add(new File(cwd, "file"));
        if (cwd.getParentFile() != null) {
            candidateDirs.add(new File(cwd.getParentFile(), "file"));
        }
        for (File dir : candidateDirs) {
            File candidate = new File(dir, normalizedFileName);
            if (candidate.exists() && candidate.isFile()) {
                return candidate;
            }
        }
        return null;
    }

    private ResponseEntity<byte[]> buildFileResponse(File file, String fileName) throws IOException {
        HttpHeaders headers = new HttpHeaders();
        if (fileName != null) {
            String lower = fileName.toLowerCase();
            if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) {
                headers.setContentType(MediaType.IMAGE_JPEG);
            } else if (lower.endsWith(".png")) {
                headers.setContentType(MediaType.IMAGE_PNG);
            } else if (lower.endsWith(".gif")) {
                headers.setContentType(MediaType.IMAGE_GIF);
            } else if (lower.endsWith(".webp")) {
                headers.setContentType(MediaType.parseMediaType("image/webp"));
            } else {
                headers.setContentType(MediaType.APPLICATION_OCTET_STREAM);
            }
            headers.setContentDispositionFormData("attachment", fileName);
        } else {
            headers.setContentType(MediaType.APPLICATION_OCTET_STREAM);
        }
        return new ResponseEntity<byte[]>(FileUtils.readFileToByteArray(file), headers, HttpStatus.OK);
    }
	/**
	 * 上传文件
	 */
	@RequestMapping("/upload")
    @IgnoreAuth
	public R upload(@RequestParam("file") MultipartFile file,String type) throws Exception {
		if (file.isEmpty()) {
			throw new EIException("上传文件不能为空");
		}
		String fileExt = file.getOriginalFilename().substring(file.getOriginalFilename().lastIndexOf(".")+1);
		File path = new File(ResourceUtils.getURL("classpath:static").getPath());
		if(!path.exists()) {
		    path = new File("");
		}
		File upload = new File(path.getAbsolutePath(),"/file/");
		if(!upload.exists()) {
		    upload.mkdirs();
		}
		String fileName = new Date().getTime()+"."+fileExt;
        if(StringUtils.isNotBlank(type) && type.contains("_template")) {
            fileName = type + "."+fileExt;
            new File(upload.getAbsolutePath()+"/"+fileName).deleteOnExit();
        }
		File dest = new File(upload.getAbsolutePath()+"/"+fileName);
		file.transferTo(dest);
		/**
  		 * 如果使用idea或者eclipse重启项目，发现之前上传的图片或者文件丢失，将下面一行代码注释打开
   		 * 请将以下的"D:\\cl123456\\src\\main\\resources\\static\\file"替换成你本地项目的upload路径，
 		 * 并且项目路径不能存在中文、空格等特殊字符
 		 */
//		FileUtils.copyFile(dest, new File("D:\\cl123456\\src\\main\\resources\\static\\file"+"/"+fileName)); /**修改了路径以后请将该行最前面的//注释去掉**/
		if(StringUtils.isNotBlank(type) && type.equals("1")) {
			ConfigEntity configEntity = configService.selectOne(new EntityWrapper<ConfigEntity>().eq("name", "faceFile"));
			if(configEntity==null) {
				configEntity = new ConfigEntity();
				configEntity.setName("faceFile");
				configEntity.setValue(fileName);
			} else {
				configEntity.setValue(fileName);
			}
			configService.insertOrUpdate(configEntity);
		}
		return R.ok().put("file", fileName);
	}
	
	/**
	 * 下载文件
	 */
	@IgnoreAuth
	@RequestMapping("/download")
	public ResponseEntity<byte[]> download(@RequestParam String fileName) {
		try {
			// 兼容数据库里可能存 "file/xxx.png" 的历史数据
			String normalizedFileName = fileName;
			if(normalizedFileName.startsWith("file/")) {
				normalizedFileName = normalizedFileName.substring("file/".length());
			}
			if(normalizedFileName.startsWith("/file/")) {
				normalizedFileName = normalizedFileName.substring("/file/".length());
			}
			File file = resolveExistingFile(normalizedFileName);
			if(file != null){
			    return buildFileResponse(file, normalizedFileName);
			}
            // 历史数据可能引用了已删除文件，兜底返回默认图片避免前端整页出现 broken image
            File fallbackFile = resolveExistingFile("1773852592063.jpg");
            if (fallbackFile == null) {
                fallbackFile = resolveExistingFile("1773852636183.jpg");
            }
            if (fallbackFile != null) {
                return buildFileResponse(fallbackFile, fallbackFile.getName());
            }
		} catch (IOException e) {
			e.printStackTrace();
		}
		return new ResponseEntity<byte[]>(HttpStatus.NOT_FOUND);
	}
	
}
